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

test_that("a collider is affected by the drug and the event, and conditioned on", {
  dag <- pv_dag("D", "E") |> add_collider("Hospitalised", drug = "+", event = "-")
  expect_setequal(arrows(dag, "Hospitalised"), c("D + Hospitalised", "E - Hospitalised"))
  expect_true(dag$nodes$conditioned[dag$nodes$name == "Hospitalised"])

  dag <- pv_dag("D", "E") |> add_collider("Hospitalised", conditioned = FALSE)
  expect_false(dag$nodes$conditioned[dag$nodes$name == "Hospitalised"])
})

test_that("a collider records what leads to selection", {
  dag <- pv_dag("D", "E") |>
    add_collider("Hospitalised") |>
    add_collider("Suspicion", selected_when = "both")
  selected_when <- setNames(dag$nodes$selected_when, dag$nodes$name)
  expect_equal(selected_when[["Hospitalised"]], "either")
  expect_equal(selected_when[["Suspicion"]], "both")
  expect_equal(selected_when[["Re"]], "either")
  expect_error(add_collider(dag, "F", selected_when = "all"), "should be one of")
})

test_that("variables in the DAG can be conditioned on", {
  dag <- pv_dag("D", "E") |>
    add_confounder(c("Age", "Indication")) |>
    condition_on("Age")
  conditioned <- setNames(dag$nodes$conditioned, dag$nodes$name)
  expect_true(conditioned[["Age"]])
  expect_false(conditioned[["Indication"]])
  expect_match(plot(dag)$x$diagram, "\"Age\" [shape = square", fixed = TRUE)
  expect_error(condition_on(dag, "Agee"), "Not in the DAG: Agee")
})

test_that("a surrogate is caused by the variable it stands for, and is recorded", {
  dag <- pv_dag("D", "E") |>
    add_confounder("Bipolar disorder", drug = "+", event = "+") |>
    add_surrogate("Lithium", of = "Bipolar disorder")
  expect_setequal(arrows(dag, "Lithium"), c("Bipolar disorder + Lithium", "Lithium + Lithium*"))
  expect_match(plot(dag)$x$diagram, "\"Lithium\" [shape = ellipse, color = peru]", fixed = TRUE)
  expect_error(add_surrogate(dag, "Valproate", of = "Bipolar"), "Not in the DAG: Bipolar")
})

test_that("a composite is caused by the records it combines", {
  dag <- pv_dag("D", "E") |>
    add_confounder(c("A", "B")) |>
    add_measurement(c("A", "B"))
  composite <- add_composite(dag, "A or B", of = c("A*", "B*"))
  expect_setequal(arrows(composite, "A or B"), c("A* + A or B", "B* + A or B"))
  expect_match(
    plot(restrict_to(composite, "A or B"))$x$diagram,
    "\"A or B\" [shape = square, color = orange]",
    fixed = TRUE
  )
  expect_error(add_composite(dag, "A or B", of = "A*"), "two or more records")
  expect_error(add_composite(dag, "A or B", of = c("A", "B")), "two or more records")
  expect_error(add_composite(dag, "A or D", of = c("A*", "D*")), "two or more records")
})
