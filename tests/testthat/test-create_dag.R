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

test_that("apostrophes and quotes in names and labels are escaped", {
  diagram <- create_dag("Drug \"A\"", "Crohn's disease",
    label_inquiry = "Crohn's",
    confounder_path = list(nodes = "Parent's age", signs = c("+", "+"), label = "Confounder's path")
  )$x$diagram

  expect_match(diagram, "Drug &quot;A&quot;", fixed = TRUE)
  for (text in c("Crohn&#39;s disease", "Parent&#39;s age", "Confounder&#39;s path")) {
    expect_match(diagram, text, fixed = TRUE)
  }
  expect_false(grepl("['\"]s", diagram))
})

test_that("collider chain puts each sign on its own edge", {
  diagram <- create_dag("D", "E",
    collider_path = list(nodes = c("F", "G"), signs = c("+", "-", "+"), label = "")
  )$x$diagram

  expect_match(diagram, "['\"]D['\"] -> ['\"]F['\"] \\[label = ['\"]\\+['\"]")
  expect_match(diagram, "['\"]F['\"] -> ['\"]G['\"] \\[label = ['\"]-['\"]")
  expect_match(diagram, "['\"]E['\"] -> ['\"]G['\"] \\[label = ['\"]\\+['\"]")
})

test_that("paths need exactly one more sign than nodes", {
  nodes <- c("A", "B")
  for (signs in list(NULL, c("+", "-"), c("+", "-", "+", "-"))) {
    path <- list(nodes = nodes, signs = signs, label = "")
    expect_error(create_dag("D", "E", confounder_path = path), "`confounder_path` needs 3 signs")
    expect_error(create_dag("D", "E", collider_path = path), "`collider_path` needs 3 signs")
  }

  path <- list(nodes = nodes, signs = c("", "", ""), label = "")
  expect_s3_class(create_dag("D", "E", confounder_path = path), "grViz")
  expect_s3_class(create_dag("D", "E", collider_path = path), "grViz")
})
