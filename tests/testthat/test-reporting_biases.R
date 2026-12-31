arrows <- function(dag, name) {
  edges <- dag$edges[dag$edges$from %in% name | dag$edges$to %in% name, ]
  paste(edges$from, edges$sign, edges$to)
}

test_that("variables can be measured", {
  dag <- pv_dag("D", "E") |>
    add_confounder(c("Age", "Sex")) |>
    add_measurement(c("Age", "Sex"))
  expect_equal(arrows(dag, c("Age*", "Sex*")), c("Age + Age*", "Sex + Sex*"))
  expect_equal(dag$nodes$role[dag$nodes$name == "Age*"], "measurement")
  expect_error(add_measurement(dag, "Agee"), "Not in the DAG: Agee")
  expect_error(add_measurement(dag, "Age"), "Already in the DAG: Age*", fixed = TRUE)
})

test_that("a competing drug causes the event and is reported", {
  dag <- pv_dag("D", "E") |> add_drug_competition("D2")
  expect_setequal(arrows(dag, c("D2", "D2*")), c("D2 + E", "D2 + D2*", "D2* + Rd"))
  expect_equal(bias_paths(dag)$bias, "negative")
  expect_equal(nrow(bias_paths(condition_on(dag, "D2*"))), 0)
})

test_that("a competing event is caused by the drug and is reported", {
  dag <- pv_dag("D", "E") |> add_event_competition("E2")
  expect_setequal(arrows(dag, c("E2", "E2*")), c("D + E2", "E2 + E2*", "E2* + Re"))
  expect_equal(bias_paths(dag)$bias, "negative")
})

test_that("background dilution comes from another drug and event", {
  dag <- pv_dag("D", "E") |> add_background_dilution("D3", "E3")
  expect_setequal(
    arrows(dag, c("D3", "E3", "D3*", "E3*")),
    c("D3 + E3", "D3 + D3*", "E3 + E3*", "D3* + Rd", "E3* + Re")
  )
  expect_equal(bias_paths(dag)$bias, "positive")
})

test_that("reporting biases can be combined and repeated", {
  dag <- pv_dag("D", "E") |>
    add_drug_competition(c("D2", "D4")) |>
    add_event_competition("E2") |>
    add_background_dilution("D3", "E3")
  expect_equal(sort(bias_paths(dag)$bias), c("negative", "negative", "negative", "positive"))
})
