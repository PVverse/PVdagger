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

#' Add a collider
#'
#' A collider is affected by both the drug and the event. Conditioning on it, for
#' example by only studying hospitalised patients, creates an association
#' between them even if the drug has no effect.
#'
#' The direction of this bias depends on what leads to selection. Suppose that
#' the drug and the event both make selection more likely:
#' * "either": one of them is enough. Among those selected, people without the
#'   drug tend to have the event, so the association is negative. This is also how
#'   other drugs and events in a report compete with those of interest.
#' * "both": they are mostly selected when they occur together, so the
#'   association is positive. For example, reports made because someone suspects
#'   that the drug caused the event.
#'
#' If each raises the chance of selection independently of the other, there is no
#' bias.
#'
#' @inheritParams add_confounder
#' @param selected_when Character. Whether "either" the drug or the event is
#'   enough to be selected, or "both" are needed.
#' @param conditioned Logical. Whether the collider is conditioned on. If not, it
#'   does not cause bias.
#'
#' @return The DAG with the new variables and their arrows.
#' @export
#'
#' @examples
#' pv_dag("Drug A", "Bleeding") |>
#'   add_collider("Hospitalised", drug = "+", event = "+")
#'
#' pv_dag("Drug A", "Bleeding") |>
#'   add_collider("Suspicion", drug = "+", event = "+", selected_when = "both")
add_collider <- function(dag, name, drug = "", event = "",
                         selected_when = c("either", "both"), conditioned = TRUE) {
  selected_when <- match.arg(selected_when)
  dag <- add_variable(dag, name, conditioned = conditioned, selected_when = selected_when)
  dag <- add_arrow(dag, dag$drug, name, sign = drug)
  add_arrow(dag, dag$event, name, sign = event)
}

#' Condition on variables
#'
#' Marks variables that are already in the DAG as conditioned on, for example
#' because the analysis is adjusted for them, stratified by them or restricted to
#' some of their values. They are drawn as squares.
#'
#' Conditioning on a confounder removes the bias it causes. Conditioning on a
#' collider causes bias, and conditioning on a mediator hides part of the causal
#' effect.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more variables in the DAG.
#'
#' @return The DAG with the variables conditioned on.
#' @export
#'
#' @examples
#' pv_dag("Drug A", "Bleeding") |>
#'   add_confounder("Age", drug = "+", event = "+") |>
#'   condition_on("Age")
condition_on <- function(dag, name) {
  unknown <- setdiff(name, dag$nodes$name)
  if (length(unknown)) {
    stop("Not in the DAG: ", toString(unknown), ".", call. = FALSE)
  }
  dag$nodes$conditioned[dag$nodes$name %in% name] <- TRUE
  dag
}
