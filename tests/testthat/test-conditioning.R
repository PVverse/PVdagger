biases <- function(dag) bias_paths(dag)$bias
notes <- function(dag) bias_paths(dag)$note
details <- ", and details such as severity or dose do not differ with the drug"

test_that("no method is certain to work if the absence of a record is ambiguous", {
  dag <- pv_dag("D", "E") |>
    add_confounder("Migraine", drug = "+", event = "+") |>
    add_measurement("Migraine")
  expect_equal(biases(restrict_to(dag, "Migraine*")), "positive")
  expect_equal(biases(exclude(dag, "Migraine*")), "positive")
  expect_equal(biases(stratify_by(dag, "Migraine*")), "positive")
  expect_equal(biases(adjust_for(dag, "Migraine*")), "positive")
})

test_that("every method can work if the absence of a record is informative", {
  dag <- pv_dag("D", "E") |>
    add_confounder("Sex", drug = "+", event = "+") |>
    add_measurement("Sex", absence = "informative")
  expect_equal(notes(restrict_to(dag, "Sex*")), "closed only if Sex* is always true")
  for (method in list(exclude, stratify_by, adjust_for)) {
    expect_equal(notes(method(dag, "Sex*")), "closed only if Sex* is recorded without errors")
  }
  expect_length(biases(condition_on(dag, "Sex")), 0)
})

test_that("excluding a competitor works unless it is also a confounder", {
  dag <- pv_dag("D", "E") |> add_drug_competition("D2")
  expect_length(biases(exclude(dag, "D2*")), 0)

  coprescribed <- add_variable(dag, "Hypertension") |>
    add_arrow("Hypertension", c("D", "D2"), sign = "+")
  expect_equal(sort(biases(coprescribed)), c("negative", "positive"))
  expect_equal(biases(exclude(coprescribed, "D2*")), "positive")
  expect_equal(notes(restrict_to(coprescribed, "D2*")), paste0("closed only if D2* is always true", details))
})

test_that("conditioning on a collider depends on the method", {
  dag <- pv_dag("D", "E") |>
    add_collider("F", drug = "+", event = "+", conditioned = FALSE) |>
    add_measurement("F")
  expect_equal(biases(restrict_to(dag, "F*")), "negative")
  expect_equal(biases(exclude(dag, "F*")), "unclear")
  expect_equal(biases(stratify_by(dag, "F*")), "unclear")
  expect_equal(biases(adjust_for(dag, "F*")), "unclear")
})

test_that("only variables other than the drug and event can be conditioned on", {
  dag <- pv_dag("D", "E")
  expect_error(restrict_to(dag, "Sexx*"), "Not in the DAG: Sexx*", fixed = TRUE)
  expect_error(exclude(dag, "D*"), "always in the DAG")
  expect_error(condition_on(dag, "Rd"), "always in the DAG")
})

test_that("bias_paths() notes what a record does to the bias", {
  dag <- pv_dag("D", "E") |>
    add_confounder(c("Migraine", "Age"), drug = "+", event = "+") |>
    add_measurement("Migraine")
  ambiguous <- "may be amplified: the absence of Migraine* is ambiguous"
  expect_equal(notes(dag), c("", ""))
  expect_equal(notes(exclude(dag, "Migraine*")), c(ambiguous, ""))
  expect_equal(
    notes(stratify_by(dag, "Migraine*")),
    c(paste0(ambiguous, ", so use only the stratum that records it"), "")
  )
  expect_equal(
    notes(adjust_for(dag, "Migraine*")),
    c(paste0(ambiguous, ", and adjusting pools the reports with and without it"), "")
  )
  expect_equal(notes(restrict_to(dag, "Migraine*")), c(paste0("closed only if Migraine* is always true", details), ""))
})

test_that("colliders have no note about amplification", {
  dag <- pv_dag("D", "E") |>
    add_collider("F", drug = "+", event = "+", conditioned = FALSE) |>
    add_measurement("F") |>
    exclude("F*")
  expect_equal(bias_paths(dag)$note, "")
})

test_that("restricting to a surrogate works only if it is specific", {
  dag <- pv_dag("D", "E") |>
    add_confounder("Bipolar disorder", drug = "+", event = "+") |>
    add_surrogate("Lithium", of = "Bipolar disorder")
  expect_equal(nrow(bias_paths(dag)), 1)
  expect_equal(
    notes(restrict_to(dag, "Lithium*")),
    paste0("closed only if Lithium is specific to Bipolar disorder and Lithium* is always true", details)
  )
  for (method in list(exclude, stratify_by, adjust_for)) {
    paths <- bias_paths(method(dag, "Lithium*"))
    expect_equal(paths$bias, "positive")
    expect_match(paths$note, "the absence of Lithium* is ambiguous", fixed = TRUE)
  }
})

test_that("restricting to a composite works only if every record tells the same variable", {
  dag <- pv_dag("D", "E") |>
    add_confounder("Bipolar disorder", drug = "+", event = "+") |>
    add_measurement("Bipolar disorder") |>
    add_surrogate("Lithium", of = "Bipolar disorder") |>
    add_composite("Either", of = c("Bipolar disorder*", "Lithium*"))
  expect_equal(notes(restrict_to(dag, "Either")), paste(
    "closed only if Bipolar disorder* is always true and",
    paste0("Lithium is specific to Bipolar disorder and Lithium* is always true", details)
  ))
  expect_match(notes(exclude(dag, "Either")), "the absence of Either is ambiguous")

  # Also when both are on the path
  chain <- pv_dag("D", "E") |>
    add_variable(c("A", "B")) |>
    add_arrow("A", c("D", "B"), sign = "+") |>
    add_arrow("B", "E", sign = "+") |>
    add_measurement(c("A", "B")) |>
    add_composite("Either", of = c("A*", "B*")) |>
    restrict_to("Either")
  expect_false(any(grepl("closed", notes(chain))))
})

test_that("restricting to a composite of different variables causes collider bias", {
  dag <- pv_dag("D", "E") |>
    add_variable(c("A", "B")) |>
    add_arrow("A", "D", sign = "+") |>
    add_arrow("B", "E", sign = "+") |>
    add_measurement(c("A", "B")) |>
    add_composite("Either", of = c("A*", "B*"))
  expect_length(biases(dag), 0)
  expect_equal(biases(restrict_to(dag, "Either")), "negative")
})

test_that("the drawing tells how a record is conditioned on", {
  dag <- pv_dag("D", "E") |>
    add_confounder("A", drug = "+", event = "+") |>
    add_measurement("A")
  node <- function(dag) grep("^\"A\\*\" \\[", strsplit(plot(dag)$x$diagram, "\n")[[1]], value = TRUE)
  expect_equal(node(dag), "\"A*\" [shape = ellipse, color = orange]")
  expect_equal(node(condition_on(dag, "A*")), "\"A*\" [shape = box, color = orange]")
  expect_equal(
    node(restrict_to(dag, "A*")),
    "\"A*\" [shape = box, color = orange, label = \"A*\\nonly with\", fillcolor = gold]"
  )
  expect_equal(
    node(exclude(dag, "A*")),
    "\"A*\" [shape = box, color = orange, label = \"A*\\nonly without\", fillcolor = lightgrey]"
  )
  expect_equal(
    node(stratify_by(dag, "A*")),
    "\"A*\" [shape = box, color = orange, label = \"A*\\nby stratum\", style = striped, fillcolor = \"gold:white\"]"
  )
  expect_equal(
    node(adjust_for(dag, "A*")),
    "\"A*\" [shape = box, color = orange, label = \"A*\\nadjusted\", fillcolor = lightgoldenrod1]"
  )
})
