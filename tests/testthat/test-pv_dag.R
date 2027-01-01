arrows <- function(dag) paste(dag$edges$from, dag$edges$to, sep = " -> ")

test_that("the drug and event are always measured and reported", {
  dag <- pv_dag("D", "E")
  expect_equal(dag$nodes$name, c("D", "E", "D*", "E*", "Rd", "Re"))
  expect_setequal(arrows(dag), c("D -> D*", "E -> E*", "D* -> Rd", "E* -> Re", "D -> E"))
})

test_that("scenario sets the arrow between drug and event", {
  drug_event_sign <- function(scenario) {
    dag <- pv_dag("D", "E", scenario)
    dag$edges$sign[arrows(dag) == "D -> E"]
  }
  expect_equal(drug_event_sign("inquiry"), "?")
  expect_equal(drug_event_sign("causal"), "")
  expect_length(drug_event_sign("non-causal"), 0)
  expect_error(pv_dag("D", "E", "Causal"), "should be one of")
})

test_that("variables and arrows can be added", {
  dag <- pv_dag("D", "E") |>
    add_variable("Age", conditioned = TRUE) |>
    add_arrow("Age", c("D", "E"), sign = c("+", "-"))
  expect_true(dag$nodes$conditioned[dag$nodes$name == "Age"])
  expect_equal(dag$edges$sign[dag$edges$from == "Age"], c("+", "-"))
})

test_that("mistakes give clear errors", {
  dag <- pv_dag("D", "E")
  expect_error(pv_dag(c("D", "D2"), "E"), "single name")
  expect_error(pv_dag("D", "D"), "Already in the DAG: D")
  expect_error(add_variable(dag, "D"), "Already in the DAG: D")
  expect_error(add_arrow(dag, "Agee", "D"), "Not in the DAG: Agee")
  expect_error(add_arrow(dag, "D", "Re", sign = "plus"), "`sign` must be")
  expect_error(add_arrow(dag, "D", "D*"), "already an arrow")
  expect_error(add_arrow(dag, "E", "D"), "cycle")
  expect_error(add_arrow(dag, "D", "D"), "cycle")
})

test_that("show chooses the layers to draw", {
  dag <- pv_dag("D", "E")
  drawn <- function(show) plot(dag, show = show)$x$diagram
  expect_s3_class(plot(dag), "grViz")
  expect_match(drawn("reporting"), "\"Rd\"")
  expect_match(drawn("measurement"), "\"D*\"", fixed = TRUE)
  expect_no_match(drawn("measurement"), "\"Rd\"")
  expect_no_match(drawn("causal"), "\"D*\"", fixed = TRUE)
})

test_that("special characters in names are kept", {
  diagram <- plot(pv_dag("Drug A", "Crohn's"))$x$diagram
  expect_match(diagram, "\"Drug A\" -> \"Crohn&#39;s\"", fixed = TRUE)
})

test_that("unsigned arrows are +/-, and only the + to Rd and Re is not drawn", {
  drawn <- function(dag, arrow) {
    lines <- strsplit(plot(dag)$x$diagram, "\n")[[1]]
    sub(".*headlabel = \"([^\"]*)\".*", "\\1", lines[startsWith(lines, arrow)])
  }
  dag <- pv_dag("D", "E") |>
    add_confounder("Age", drug = "+") |>
    add_variable(c("A", "B")) |>
    add_arrow("A", "Rd", sign = "-") |>
    add_arrow("B", "Rd")
  expect_equal(drawn(dag, "\"Age\" -> \"D\""), "+")
  expect_equal(drawn(dag, "\"Age\" -> \"E\""), "+/-")
  expect_equal(drawn(dag, "\"D*\" -> \"Rd\""), "")
  expect_equal(drawn(dag, "\"E*\" -> \"Re\""), "")
  expect_equal(drawn(dag, "\"A\" -> \"Rd\""), "-")
  expect_equal(drawn(dag, "\"B\" -> \"Rd\""), "+/-")
  expect_equal(drawn(dag, "\"D\" -> \"E\""), "?")
  expect_equal(drawn(pv_dag("D", "E", scenario = "causal"), "\"D\" -> \"E\""), "")
  expect_equal(dag$edges$sign[dag$edges$from == "D*"], "+")
})

test_that("the legend explains only what is drawn", {
  texts <- c(
    "Real world", "Surrogate", "Record", "Reporting process", "Conditioned on",
    "Positive bias", "Negative bias", "No bias, or unclear direction",
    "Effect in question", "No sign given"
  )
  explained <- function(dag, ...) {
    diagram <- plot(dag, legend = TRUE, ...)$x$diagram
    texts[vapply(texts, grepl, logical(1), x = diagram, fixed = TRUE)]
  }
  dag <- pv_dag("D", "E")
  expect_no_match(plot(dag)$x$diagram, "Legend")
  expect_equal(explained(dag), texts[c(1, 3, 4, 5, 8, 9)])
  expect_equal(explained(dag, show = "causal"), texts[c(1, 9)])
  expect_equal(explained(pv_dag("D", "E", scenario = "non-causal"), show = "causal"), texts[1])

  dag <- dag |>
    add_confounder("A", drug = "+", event = "+") |>
    add_confounder("B", drug = "+", event = "-") |>
    add_confounder("C") |>
    add_surrogate("S", of = "A")
  expect_equal(explained(dag), texts)
})
