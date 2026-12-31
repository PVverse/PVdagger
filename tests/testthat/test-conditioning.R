biases <- function(dag) bias_paths(dag)$bias

test_that("only restricting works if the absence of a record is ambiguous", {
  dag <- pv_dag("D", "E") |>
    add_confounder("Migraine", drug = "+", event = "+") |>
    add_measurement("Migraine")
  expect_length(biases(restrict_to(dag, "Migraine*")), 0)
  expect_equal(biases(exclude(dag, "Migraine*")), "positive")
  expect_equal(biases(stratify_by(dag, "Migraine*")), "positive")
})

test_that("every method works if the absence of a record is informative", {
  dag <- pv_dag("D", "E") |>
    add_confounder("Sex", drug = "+", event = "+") |>
    add_measurement("Sex", absence = "informative")
  for (method in list(restrict_to, exclude, stratify_by)) {
    expect_length(biases(method(dag, "Sex*")), 0)
  }
})

test_that("excluding a competitor works unless it is also a confounder", {
  dag <- pv_dag("D", "E") |> add_drug_competition("D2")
  expect_length(biases(exclude(dag, "D2*")), 0)

  coprescribed <- add_variable(dag, "Hypertension") |>
    add_arrow("Hypertension", c("D", "D2"), sign = "+")
  expect_equal(sort(biases(coprescribed)), c("negative", "positive"))
  expect_equal(biases(exclude(coprescribed, "D2*")), "positive")
  expect_length(biases(restrict_to(coprescribed, "D2*")), 0)
})

test_that("conditioning on a collider depends on the method", {
  dag <- pv_dag("D", "E") |>
    add_collider("F", drug = "+", event = "+", conditioned = FALSE) |>
    add_measurement("F")
  expect_equal(biases(restrict_to(dag, "F*")), "negative")
  expect_equal(biases(exclude(dag, "F*")), "positive")
  expect_equal(biases(stratify_by(dag, "F*")), "unclear")
})

test_that("only variables other than the drug and event can be conditioned on", {
  dag <- pv_dag("D", "E")
  expect_error(restrict_to(dag, "Sexx*"), "Not in the DAG: Sexx*", fixed = TRUE)
  expect_error(exclude(dag, "D*"), "always in the DAG")
  expect_error(condition_on(dag, "Rd"), "always in the DAG")
})
