test_that("event competition bias labels Rd and Re correctly", {
  diagram <- create_dag("D", "E",
    add_measurements = TRUE,
    event_competition_bias = "E2"
  )$x$diagram

  expect_match(diagram, "Rd \\[label = ['\"]Rd['\"]")
  expect_match(diagram, "Re \\[label = ['\"]Re['\"]")
  expect_false(grepl("Rd \\[label = ['\"]Re['\"]", diagram))
})
