#' Add how variables are measured
#'
#' Adds, for each variable, how it is recorded in the data: "Age*" is the
#' measurement of "Age". The drug and the event are always measured.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more variables in the DAG.
#'
#' @return The DAG with the measurements.
#' @export
#'
#' @examples
#' pv_dag("Drug A", "Bleeding") |>
#'   add_confounder("Age", drug = "+", event = "+") |>
#'   add_measurement("Age")
add_measurement <- function(dag, name) {
  measured <- paste0(name, "*")
  group <- dag$nodes$group[match(name, dag$nodes$name)]
  dag <- add_variable(dag, measured, role = "measurement", group = group)
  add_arrow(dag, name, measured, sign = "+")
}

#' Add biases from the other reports in the database
#'
#' Drugs and events are compared with the rest of the database, which only
#' contains reports with at least one drug and one event. Other drugs and events
#' therefore compete with those of interest to be in a report.
#'
#' * Drug competition: another drug that causes the event makes the event common in
#'   the background, and can hide a signal.
#' * Event competition: another event that the drug causes takes up its reports, and
#'   can hide a signal.
#' * Background dilution: another drug that causes another event makes the event
#'   of interest rare in the background, and can inflate a signal.
#'
#' To see the effect of removing the reports with a competitor, use
#' [condition_on()] on its measurement.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more competing drugs, or events.
#' @param drug,event Character. The names of the other drug and of the event that
#'   it causes.
#'
#' @return The DAG with the new variables, their measurements and their arrows.
#' @export
#'
#' @examples
#' dag <- pv_dag("Drug A", "Bleeding") |>
#'   add_drug_competition("Drug B") |>
#'   add_event_competition("Rash") |>
#'   add_background_dilution("Drug C", "Nausea")
#' bias_paths(dag)
#'
#' # Without the reports of Drug B
#' bias_paths(condition_on(dag, "Drug B*"))
add_drug_competition <- function(dag, name) {
  dag <- add_variable(dag, name, group = "Drug Competition Bias")
  dag <- add_measurement(dag, name)
  dag <- add_arrow(dag, name, dag$event, sign = "+")
  add_arrow(dag, paste0(name, "*"), "Rd", sign = "+")
}

#' @rdname add_drug_competition
#' @export
add_event_competition <- function(dag, name) {
  dag <- add_variable(dag, name, group = "Event Competition Bias")
  dag <- add_measurement(dag, name)
  dag <- add_arrow(dag, dag$drug, name, sign = "+")
  add_arrow(dag, paste0(name, "*"), "Re", sign = "+")
}

#' @rdname add_drug_competition
#' @export
add_background_dilution <- function(dag, drug, event) {
  dag <- add_variable(dag, c(drug, event), group = "Background Dilution")
  dag <- add_measurement(dag, c(drug, event))
  dag <- add_arrow(dag, drug, event, sign = "+")
  dag <- add_arrow(dag, paste0(drug, "*"), "Rd", sign = "+")
  add_arrow(dag, paste0(event, "*"), "Re", sign = "+")
}
