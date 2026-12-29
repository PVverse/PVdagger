test_that("event competition bias labels Rd and Re correctly", {
  diagram <- create_dag("D", "E",
    add_measurements = TRUE,
    event_competition_bias = "E2"
  )$x$diagram

  expect_match(diagram, "Rd \\[label = ['\"]Rd['\"]")
  expect_match(diagram, "Re \\[label = ['\"]Re['\"]")
  expect_false(grepl("Rd \\[label = ['\"]Re['\"]", diagram))
})

test_that("scenario accepts only the documented values", {
  for (s in c("inquiry", "causal", "non-causal")) {
    expect_s3_class(create_dag("D", "E", scenario = s), "grViz")
  }
  expect_error(create_dag("D", "E", scenario = "Causal"), "should be one of")
})

test_that("names with spaces or hyphens stay single nodes", {
  diagram <- create_dag("Drug A", "COVID-19",
    add_measurements = TRUE,
    confounder_path = list(nodes = c("Age group", "Co-medication"), signs = c("+", "+", "+")),
    surrogate_confounder = list(surrogate = "Birth year", root = "Age group"),
    collider_path = list(nodes = c("Hospital stay", "Follow-up"), signs = c("+", "+", "+")),
    notoriety_bias = "Media attention"
  )$x$diagram

  # Drop quoted text: no part of a name should remain
  unquoted <- gsub("\"[^\"]*\"|'[^']*'", "", diagram)
  expect_false(grepl("Drug|COVID|Age|medication|Birth|Hospital|Follow|Media", unquoted))
  expect_match(diagram, "['\"]Drug A['\"] -> ['\"]COVID-19['\"]")
})
