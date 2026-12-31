arrows <- function(dag, name) {
  edges <- dag$edges[dag$edges$from %in% name | dag$edges$to %in% name, ]
  paste(edges$from, edges$sign, edges$to)
}

test_that("a confounder points to the drug and to the event", {
  dag <- pv_dag("D", "E") |> add_confounder("Age", drug = "+", event = "-")
  expect_setequal(arrows(dag, "Age"), c("Age + D", "Age - E"))
})

test_that("a mediator lies between the drug and the event", {
  dag <- pv_dag("D", "E") |> add_mediator("Platelets", drug = "-", event = "+")
  expect_setequal(arrows(dag, "Platelets"), c("D - Platelets", "Platelets + E"))
})

test_that("several variables can be added and linked", {
  dag <- pv_dag("D", "E") |>
    add_confounder(c("Age", "Indication"), drug = "+", event = c("+", "-")) |>
    add_mediator("Platelets") |>
    add_arrow("Age", "Platelets", sign = "-")
  expect_setequal(arrows(dag, "Indication"), c("Indication + D", "Indication - E"))
  expect_setequal(arrows(dag, "Age"), c("Age + D", "Age + E", "Age - Platelets"))
})
