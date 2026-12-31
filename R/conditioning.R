#' Condition on variables
#'
#' Marks variables that are already in the DAG as conditioned on, as if they were
#' perfectly known. They are drawn as squares. To describe how an analysis
#' conditions on what is recorded, use [restrict_to()], [exclude()] or
#' [stratify_by()].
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
  set_conditioned(dag, name, method = "")
}

#' Restrict to, exclude or stratify by what is recorded
#'
#' Three ways to condition on a measurement, such as "Migraine*":
#' * `restrict_to()` keeps only the reports that record it.
#' * `exclude()` removes the reports that record it.
#' * `stratify_by()` analyses the reports with and without it separately, or
#'   adjusts for it, for example in a regression with an interaction.
#'
#' If something is recorded, it is assumed to be true. If it is not, it may still
#' be true, unless its absence is "informative" (see [add_measurement()]). The
#' best method therefore depends on the bias:
#' * Confounding by an indication, comorbidity or co-prescribed drug: restrict to
#'   the reports that record it. Among the others, users of the drug may still
#'   have the indication while users of other drugs do not, so excluding, or
#'   pooling the strata, can even amplify the bias.
#' * Confounding by a variable recorded reliably, such as sex: stratify, which
#'   keeps all the reports.
#' * Competition and background dilution: exclude the competitor. These biases
#'   come from what is recorded, so its absence is not a problem. If the competitor
#'   is also a confounder, for example a co-prescribed drug, restrict instead.
#' * Colliders and mediators: do not condition on them.
#'
#' Restricting leaves fewer reports, and the results may not apply to the others.
#'
#' @inheritParams condition_on
#'
#' @return The DAG with the variables conditioned on.
#' @references Fusaroli M, Mitchell J, Rudolph A, Rocca E, Fusaroli R. Causal
#'   Inference Tools for Pharmacovigilance: Using Causal Graphs to Identify and
#'   Address Biases in Disproportionality Analysis. Drug Safety.
#'   \doi{10.1007/s40264-025-01628-4}
#' @export
#'
#' @examples
#' dag <- pv_dag("Drug A", "Bleeding") |>
#'   add_confounder("Migraine", drug = "+", event = "+") |>
#'   add_measurement("Migraine") |>
#'   add_drug_competition("Drug B")
#' bias_paths(dag)
#'
#' # Excluding only works for the competing drug
#' bias_paths(exclude(dag, c("Migraine*", "Drug B*")))
#'
#' dag |>
#'   restrict_to("Migraine*") |>
#'   exclude("Drug B*") |>
#'   bias_paths()
restrict_to <- function(dag, name) {
  set_conditioned(dag, name, method = "restrict")
}

#' @rdname restrict_to
#' @export
exclude <- function(dag, name) {
  set_conditioned(dag, name, method = "exclude")
}

#' @rdname restrict_to
#' @export
stratify_by <- function(dag, name) {
  set_conditioned(dag, name, method = "stratify")
}

set_conditioned <- function(dag, name, method) {
  unknown <- setdiff(name, dag$nodes$name)
  if (length(unknown)) {
    stop("Not in the DAG: ", toString(unknown), ".", call. = FALSE)
  }
  core <- intersect(name, core_names(dag))
  if (length(core)) {
    stop("These are always in the DAG and cannot be conditioned on: ", toString(core), ".", call. = FALSE)
  }
  chosen <- dag$nodes$name %in% name
  dag$nodes$conditioned[chosen] <- TRUE
  dag$nodes$method[chosen] <- method
  dag
}

# The variables that are known after conditioning. A measurement also tells the
# variable it measures if it is recorded, or if its absence is informative
known_names <- function(dag) {
  nodes <- dag$nodes[dag$nodes$conditioned, ]
  tells <- nodes$role == "measurement" &
    (nodes$method == "restrict" | (nodes$method != "" & nodes$absence == "informative"))
  measured <- sub("\\*$", "", nodes$name[tells])
  union(nodes$name, intersect(measured, dag$nodes$name))
}
