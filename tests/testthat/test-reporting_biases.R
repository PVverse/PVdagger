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

test_that("reporting factors affect the measured drug and event", {
  dag <- pv_dag("D", "E") |> add_reporting_factor("Year", drug = "+", event = "-")
  expect_setequal(arrows(dag, "Year"), c("Year + D*", "Year - E*"))
  expect_equal(bias_paths(dag)$bias, "negative")
  expect_equal(nrow(bias_paths(condition_on(dag, "Year"))), 0)
  expect_match(plot(dag)$x$diagram, "\"Year\" -> \"D*\" [headlabel = \"+\", color = blue, style = dashed]", fixed = TRUE)
})

test_that("notoriety raises suspicion and prompts reports", {
  dag <- pv_dag("D", "E") |> add_notoriety()
  expect_setequal(arrows(dag, "Notoriety"), c("Notoriety + Suspicion", "Notoriety + Prompted report"))
  expect_setequal(
    arrows(dag, "Prompted report"),
    c("Notoriety + Prompted report", "Prompted report + D*", "Prompted report + E*")
  )

  # The paths that combine the two are only listed if all = TRUE
  remaining <- c("D* -> Suspicion <- E*", "D* <- Prompted report -> E*")
  expect_equal(bias_paths(dag)$path, remaining)
  expect_equal(bias_paths(dag)$bias, c("positive", "positive"))
  expect_true("D* -> Suspicion <- Notoriety -> Prompted report -> E*" %in% bias_paths(dag, all = TRUE)$path)

  # Conditioning on it does not remove the bias, and the note is only for the earlier reports
  expect_equal(bias_paths(condition_on(dag, "Notoriety"))$path, remaining)
  expect_equal(bias_paths(condition_on(dag, "Notoriety"))$note, c("", ""))
  before <- bias_paths(exclude(dag, "Notoriety"))
  expect_equal(before$path, remaining)
  expect_equal(before$note, paste(
    "closed only if Notoriety is the only reason for", c("Suspicion", "Prompted report")
  ))

  # Suspicion is not added again, in any order, unless the name is used for something else
  expect_equal(add_suspicion(dag), dag)
  other <- add_variable(pv_dag("D", "E"), "Suspicion")
  expect_error(add_suspicion(other), "Already in the DAG")

  # It can be added twice, or after suspicion
  several <- pv_dag("D", "E") |> add_suspicion() |> add_notoriety("Media") |> add_notoriety("Litigation")
  expect_setequal(several$nodes$name, c("D", "E", "D*", "E*", "Rd", "Re", "Suspicion", "Media", "Prompted report", "Litigation"))
})

test_that("ascertainment goes from one side to the measurement of the other", {
  by_drug <- pv_dag("D", "E") |> add_ascertainment("drug")
  expect_setequal(arrows(by_drug, "Ascertainment"), c("D + Ascertainment", "Ascertainment + E*"))
  expect_equal(bias_paths(by_drug)$bias, "positive")

  by_event <- pv_dag("D", "E") |> add_ascertainment("event", drug = "-", event = "+")
  expect_setequal(arrows(by_event, "Ascertainment"), c("E + Ascertainment", "Ascertainment - D*"))
  expect_equal(bias_paths(by_event)$bias, "negative")

  # Two negatives make a positive
  expect_equal(bias_paths(add_ascertainment(pv_dag("D", "E"), "drug", "-", "-"))$bias, "positive")
})

test_that("suspicion selects reports with both the drug and the event", {
  dag <- pv_dag("D", "E") |> add_suspicion()
  expect_setequal(arrows(dag, "Suspicion"), c("D* + Suspicion", "E* + Suspicion"))
  suspicion <- dag$nodes[dag$nodes$name == "Suspicion", ]
  expect_true(suspicion$conditioned)
  expect_equal(suspicion$selected_when, "both")
  expect_equal(bias_paths(dag)$bias, "positive")
})

test_that("a misrecorded indication leads to the drug and is recorded as the event", {
  dag <- pv_dag("D", "E") |> add_misrecorded_indication("Migraine")
  expect_setequal(arrows(dag, "Migraine"), c("Migraine + D", "Migraine + E*"))
  expect_equal(bias_paths(dag), data.frame(path = "D* <- D <- Migraine -> E*", bias = "positive", note = ""))
  expect_equal(nrow(bias_paths(condition_on(dag, "Migraine"))), 0)
})

test_that("measurements record what the absence of a record means", {
  dag <- pv_dag("D", "E") |>
    add_confounder(c("Migraine", "Sex")) |>
    add_measurement("Migraine") |>
    add_measurement("Sex", absence = "informative")
  absence <- setNames(dag$nodes$absence, dag$nodes$name)
  expect_equal(absence[["Migraine*"]], "ambiguous")
  expect_equal(absence[["Sex*"]], "informative")
  expect_equal(absence[["D*"]], "ambiguous")
  expect_error(add_measurement(dag, "E", absence = "unknown"), "should be one of")
})
