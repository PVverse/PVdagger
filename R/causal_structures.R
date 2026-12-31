#' Add confounders and mediators
#'
#' A confounder affects both the drug and the event. A mediator is affected by
#' the drug and affects the event, so it is part of the causal effect.
#'
#' For other structures, or to link these variables to each other, use
#' [add_variable()] and [add_arrow()].
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more new variables.
#' @param drug,event Character. The signs of the arrows between the variable and
#'   the drug, and between the variable and the event: "+", "-", "?" or "".
#'
#' @return The DAG with the new variables and their arrows.
#' @export
#'
#' @examples
#' pv_dag("Drug A", "Bleeding") |>
#'   add_confounder("Age", drug = "+", event = "+") |>
#'   add_mediator("Platelets", drug = "-", event = "-") |>
#'   add_arrow("Age", "Platelets", sign = "-")
add_confounder <- function(dag, name, drug = "", event = "") {
  dag <- add_variable(dag, name)
  dag <- add_arrow(dag, name, dag$drug, sign = drug)
  add_arrow(dag, name, dag$event, sign = event)
}

#' @rdname add_confounder
#' @export
add_mediator <- function(dag, name, drug = "", event = "") {
  dag <- add_variable(dag, name)
  dag <- add_arrow(dag, dag$drug, name, sign = drug)
  add_arrow(dag, name, dag$event, sign = event)
}
