directions <- function(dag, ...) bias_paths(dag, ...)$bias

no_effect <- pv_dag("D", "E", scenario = "non-causal")
competition <- list(
  drug = no_effect |>
    add_variable("D2") |>
    add_variable("D2*", role = "measurement") |>
    add_arrow(c("D2", "D2", "D2*"), c("E", "D2*", "Rd"), sign = "+"),
  event = no_effect |>
    add_variable("E2") |>
    add_variable("E2*", role = "measurement") |>
    add_arrow(c("D", "E2", "E2*"), c("E2", "E2*", "Re"), sign = "+"),
  dilution = no_effect |>
    add_variable(c("D3", "E3")) |>
    add_variable(c("D3*", "E3*"), role = "measurement") |>
    add_arrow(c("D3", "D3", "E3", "D3*", "E3*"), c("E3", "D3*", "E3*", "Rd", "Re"), sign = "+")
)

test_that("the causal effect is not listed as a bias", {
  expect_equal(nrow(bias_paths(pv_dag("D", "E"), all = TRUE)), 0)
  expect_equal(nrow(bias_paths(add_mediator(pv_dag("D", "E"), "M", "+", "+"), all = TRUE)), 0)
})

test_that("paths are written out, with their direction", {
  dag <- pv_dag("Drug A", "Bleeding") |>
    add_confounder("Age", drug = "+", event = "-") |>
    add_confounder("Sex")
  expect_equal(bias_paths(dag), data.frame(
    path = c(
      "Drug A* <- Drug A <- Age -> Bleeding -> Bleeding*",
      "Drug A* <- Drug A <- Sex -> Bleeding -> Bleeding*"
    ),
    bias = c("negative", "unclear"),
    note = ""
  ))
})

test_that("conditioning closes confounding and opens colliders", {
  confounded <- add_confounder(no_effect, "Age", "+", "+")
  expect_equal(directions(confounded), "positive")
  expect_length(directions(condition_on(confounded, "Age")), 0)

  collider <- add_collider(no_effect, "F", "+", "+", conditioned = FALSE)
  expect_length(directions(collider), 0)
  expect_equal(directions(condition_on(collider, "F")), "negative")

  # Conditioning on a consequence of the collider also opens it
  descendant <- add_variable(collider, "G", conditioned = TRUE) |> add_arrow("F", "G", "+")
  expect_equal(directions(descendant), "negative")
})

test_that("removing a competitor's reports removes its bias", {
  expect_length(directions(condition_on(competition$drug, "D2*")), 0)
  expect_length(directions(condition_on(competition$event, "E2*")), 0)
  expect_length(directions(condition_on(competition$dilution, "D3*")), 0)
})

test_that("Rd and Re only open colliders upstream if all = TRUE", {
  dag <- add_mediator(pv_dag("D", "E"), "M", "+", "+") |>
    add_variable("Age") |>
    add_arrow("Age", c("M", "E"), sign = "+")
  expect_equal(nrow(bias_paths(dag)), 0)
  expect_equal(bias_paths(dag, all = TRUE)$path, "D* <- D -> M <- Age -> E -> E*")
})

# Exact odds ratio between D* and E* when every variable is yes/no. A variable is
# likely (90%) if either, or both, of its causes push it up, and unlikely (10%)
# otherwise. Those conditioned on are "yes", or "no" if they are excluded.
exact_odds_ratio <- function(dag) {
  nodes <- dag$nodes
  g <- expand.grid(setNames(rep(list(0:1), nrow(nodes)), nodes$name), KEEP.OUT.ATTRS = FALSE)
  weight <- 1
  for (i in seq_len(nrow(nodes))) {
    causes <- dag$edges[dag$edges$to == nodes$name[i], ]
    pushes <- mapply(function(from, sign) g[[from]] == (sign == "+"), causes$from, causes$sign)
    likely <- if (nrow(causes) == 0) {
      FALSE
    } else if (nodes$selected_when[i] == "both") {
      rowSums(pushes) == nrow(causes)
    } else {
      rowSums(pushes) > 0
    }
    p <- ifelse(likely, 0.9, 0.1)
    value <- g[[nodes$name[i]]]
    weight <- weight * ifelse(value == 1, p, 1 - p) * (value == (nodes$method[i] != "exclude") | !nodes$conditioned[i])
  }
  total <- function(d, e) sum(weight[g[["D*"]] == d & g[["E*"]] == e])
  total(1, 1) * total(0, 0) / (total(1, 0) * total(0, 1))
}

test_that("directions match the exact odds ratios when the drug has no effect", {
  expect_equal(exact_odds_ratio(no_effect), 1)

  dags <- c(competition, list(
    add_suspicion(no_effect),
    add_misrecorded_indication(no_effect, "I")
  ))
  for (drug in c("+", "-")) {
    for (event in c("+", "-")) {
      dags <- c(dags, list(
        add_confounder(no_effect, "C", drug, event),
        add_collider(no_effect, "F", drug, event, selected_when = "either"),
        add_collider(no_effect, "F", drug, event, selected_when = "both"),
        add_collider(no_effect, "F", drug, event, selected_when = "either") |> exclude("F"),
        add_collider(no_effect, "F", drug, event, selected_when = "both") |> exclude("F")
      ))
    }
  }
  for (selected_when in c("either", "both")) { # M-bias
    dags <- c(dags, list(
      add_variable(no_effect, c("U1", "U2")) |>
        add_variable("M", conditioned = TRUE, selected_when = selected_when) |>
        add_arrow(c("U1", "U1", "U2", "U2"), c("D", "M", "E", "M"), sign = "+")
    ))
  }
  for (dag in dags) {
    expect_equal(directions(dag), if (exact_odds_ratio(dag) > 1) "positive" else "negative")
  }
})

# d-separation by another method: connect the parents of each variable that is an
# ancestor of those of interest, drop the ones conditioned on, and look for a link
separated <- function(edges, conditioned, start, end) {
  relevant <- c(start, end, conditioned)
  while (length(more <- setdiff(edges$from[edges$to %in% relevant], relevant))) {
    relevant <- c(relevant, more)
  }
  edges <- edges[edges$to %in% relevant, ]
  links <- as.matrix(edges[c("from", "to")])
  for (parents in split(edges$from, edges$to)) {
    if (length(parents) > 1) links <- rbind(links, t(utils::combn(parents, 2)))
  }
  links <- links[!(links[, 1] %in% conditioned | links[, 2] %in% conditioned), , drop = FALSE]
  reached <- start
  while (length(more <- setdiff(c(links[links[, 1] %in% reached, 2], links[links[, 2] %in% reached, 1]), reached))) {
    reached <- c(reached, more)
  }
  !end %in% reached
}

test_that("open_paths() agrees with d-separation on random DAGs", {
  set.seed(1)
  pairs <- t(utils::combn(letters[1:7], 2))
  for (i in 1:300) {
    drawn <- pairs[runif(nrow(pairs)) < 0.35, , drop = FALSE]
    edges <- data.frame(from = drawn[, 1], to = drawn[, 2])
    ends <- sample(letters[1:7], 2)
    conditioned <- sample(setdiff(letters[1:7], ends), sample(0:3, 1))
    paths <- open_paths(edges, conditioned, ends[1], ends[2])
    if ((length(paths) == 0) != separated(edges, conditioned, ends[1], ends[2])) {
      fail(paste("They disagree on random DAG", i))
    }
  }
  succeed()
})

test_that("arrows take the colour of the bias they belong to", {
  colors <- function(dag) {
    setNames(edge_colors(dag), paste(dag$edges$from, dag$edges$to))
  }
  dag <- pv_dag("D", "E") |>
    add_confounder("Pos", drug = "+", event = "+") |>
    add_confounder("Neg", drug = "+", event = "-") |>
    add_confounder("Unclear") |>
    add_confounder("Adjusted", drug = "+", event = "+") |>
    condition_on("Adjusted")
  expect_equal(unname(colors(dag)[c("Pos D", "Pos E")]), rep("crimson", 2))
  expect_equal(unname(colors(dag)[c("Neg D", "Neg E")]), rep("blue", 2))
  expect_equal(unname(colors(dag)[c("Unclear D", "Adjusted D")]), rep("black", 2))
  expect_equal(colors(dag)[["D E"]], "lightgrey")
  expect_equal(colors(dag)[["D D*"]], "black")

  # Causal arrows stay black, even when they are also on a biasing path
  mediated <- add_mediator(pv_dag("D", "E"), "M", "+", "+") |>
    add_variable("Age") |>
    add_arrow("Age", c("D", "M"), sign = "+")
  expect_equal(colors(mediated)[["M E"]], "black")
  expect_equal(colors(mediated)[["Age M"]], "crimson")

  # Equally short paths in opposite directions
  mixed <- add_variable(no_effect, c("A", "B", "C")) |>
    add_arrow(c("A", "A", "A", "B", "C"), c("D", "B", "C", "E", "E"), c("+", "+", "+", "+", "-"))
  expect_equal(colors(mixed)[["A D"]], "black")
  expect_equal(colors(mixed)[["A B"]], "crimson")
  expect_equal(colors(mixed)[["A C"]], "blue")

  expect_match(plot(dag)$x$diagram, "\"Neg\" -> \"E\" [headlabel = \"-\", color = blue", fixed = TRUE)
})

test_that("Rd and Re are spelled out in the paths and in the drawing", {
  dag <- pv_dag("D", "E") |> add_drug_competition("D2")
  expect_equal(bias_paths(dag)$path, "D* -> Any drug reported <- D2* <- D2 -> E -> E*")
  diagram <- plot(dag)$x$diagram
  expect_match(diagram, "\"Rd\" [shape = box, color = pink, label = \"Any drug\\nreported\"]", fixed = TRUE)
  expect_match(diagram, "\"Re\" [shape = box, color = pink, label = \"Any event\\nreported\"]", fixed = TRUE)
})

test_that("arrows added between the drug, the event and their records can cause bias", {
  listed <- function(from, to, sign) {
    dag <- add_arrow(pv_dag("D", "E", scenario = "non-causal"), from, to, sign = sign)
    bias_paths(dag)[c("path", "bias")]
  }
  expect_equal(listed("E", "D", "+"), data.frame(path = "D* <- D <- E -> E*", bias = "positive"))
  expect_equal(listed("D", "E*", "+"), data.frame(path = "D* <- D -> E*", bias = "positive"))
  expect_equal(listed("E", "D*", "-"), data.frame(path = "D* <- E -> E*", bias = "negative"))

  reverse <- add_arrow(pv_dag("D", "E", scenario = "non-causal"), "E", "D", sign = "+")
  expect_match(plot(reverse)$x$diagram, "\"E\" -> \"D\" [headlabel = \"+\", color = crimson", fixed = TRUE)
})
