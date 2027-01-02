#' Add how variables are measured
#'
#' Adds, for each variable, how it is recorded in the data: "Age*" is the
#' measurement of "Age". The drug and the event are always measured.
#'
#' If something is reported, it likely happened. If it is not reported, it may
#' still have happened: a missing indication or concomitant drug does not mean
#' that there was none. The absence of such a record is "ambiguous". It is
#' "informative" if the variable is recorded reliably, so that those without it
#' can be told apart from those where it is missing, as is often the case for sex.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more variables in the DAG.
#' @param absence Character. Whether the absence of a record is "ambiguous" or
#'   "informative".
#'
#' @return The DAG with the measurements.
#' @references Fusaroli M, Mitchell J, Rudolph A, Rocca E, Fusaroli R. Causal
#'   Inference Tools for Pharmacovigilance: Using Causal Graphs to Identify and
#'   Address Biases in Disproportionality Analysis. Drug Safety.
#'   \doi{10.1007/s40264-025-01628-4}
#' @export
#'
#' @examples
#' pv_dag("Drug A", "Bleeding") |>
#'   add_confounder(c("Migraine", "Sex")) |>
#'   add_measurement("Migraine") |>
#'   add_measurement("Sex", absence = "informative")
add_measurement <- function(dag, name, absence = c("ambiguous", "informative")) {
  absence <- match.arg(absence)
  measured <- paste0(name, "*")
  group <- dag$nodes$group[match(name, dag$nodes$name)]
  dag <- add_variable(dag, measured, role = "measurement", group = group)
  dag$nodes$absence[dag$nodes$name %in% measured] <- absence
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
#' To see the effect of removing the reports with a competitor, use [exclude()] on
#' its measurement.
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
#' bias_paths(exclude(dag, "Drug B*"))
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

#' Add factors that affect reporting
#'
#' A reporting factor makes the drug and the event more, or less, likely to be
#' recorded, whether or not they occurred. Examples are the calendar year, the
#' country and the type of reporter.
#'
#' Notoriety, such as media attention to a possible reaction, does not act on the
#' drug and the event separately, but on the two together, in two ways:
#' * It raises the suspicion that the drug caused the event, so people who have both
#'   are more likely to be reported (see [add_suspicion()]).
#' * It prompts reports that mention both, even if they did not occur or nobody would
#'   have linked them.
#'
#' Both can create or inflate a signal. Stratifying by the attention is not enough, as
#' the reports made after it are still biased. To describe an analysis of the earlier
#' reports only, use [exclude()] on the notoriety.
#'
#' This differs from Fusaroli et al. (2025) and from [create_dag()] in how the bias is
#' drawn, not in how to address it: the advice is still to use the earlier reports.
#' There, notoriety is a common cause of the two records, as in
#' `add_reporting_factor()`, and that DAG alone would suggest that the later reports
#' can be used too, if analysed separately. Here, the DAG agrees with the advice.
#'
#' The reports themselves can also create the attention, when an excess is noticed.
#' This cannot be drawn, as it would be a cycle. The reports that raised the
#' attention then show a signal even if it was due to chance, so look for other data
#' to confirm it.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more new variables.
#' @param drug,event Character. The signs of the arrows from the factor to the
#'   measured drug and to the measured event: "+", "-", "?" or "".
#'
#' @return The DAG with the new variables and their arrows. `add_notoriety()` also adds
#'   "Suspicion" and "Prompted report", unless they are already in the DAG.
#' @references Fusaroli M, Mitchell J, Rudolph A, Rocca E, Fusaroli R. Causal
#'   Inference Tools for Pharmacovigilance: Using Causal Graphs to Identify and
#'   Address Biases in Disproportionality Analysis. Drug Safety.
#'   \doi{10.1007/s40264-025-01628-4}
#' @export
#'
#' @examples
#' pv_dag("Drug A", "Bleeding") |>
#'   add_reporting_factor("Year", drug = "+", event = "-") |>
#'   add_notoriety("Media attention")
add_reporting_factor <- function(dag, name, drug = "", event = "") {
  dag <- add_variable(dag, name, role = "reporting")
  dag <- add_arrow(dag, name, paste0(dag$drug, "*"), sign = drug)
  add_arrow(dag, name, paste0(dag$event, "*"), sign = event)
}

#' @rdname add_reporting_factor
#' @export
add_notoriety <- function(dag, name = "Notoriety") {
  dag <- add_variable(dag, name, role = "reporting")
  if (!"Suspicion" %in% dag$nodes$name) {
    dag <- add_suspicion(dag)
  }
  if (!"Prompted report" %in% dag$nodes$name) {
    dag <- add_reporting_factor(dag, "Prompted report", drug = "+", event = "+")
  }
  dag <- add_arrow(dag, name, "Suspicion", sign = "+")
  add_arrow(dag, name, "Prompted report", sign = "+")
}

#' Add ascertainment bias
#'
#' The drug can affect how well the event is recorded, for example if patients
#' taking it are monitored more closely. In the same way, the event can affect how
#' well the drug is recorded, for example if it prompts questions about drug use.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param caused_by Character. Whether the "drug" affects how the event is
#'   recorded, or the "event" affects how the drug is recorded.
#' @param drug,event Character. The signs of the arrow on the side of the drug and
#'   of the arrow on the side of the event: "+", "-", "?" or "".
#' @param name Character. The name of the new variable.
#'
#' @return The DAG with the new variable and its arrows.
#' @export
#'
#' @examples
#' # Patients taking the drug are monitored more closely
#' pv_dag("Drug A", "Bleeding") |>
#'   add_ascertainment(caused_by = "drug", name = "Monitoring")
add_ascertainment <- function(dag, caused_by = c("drug", "event"),
                              drug = "+", event = "+", name = "Ascertainment") {
  caused_by <- match.arg(caused_by)
  dag <- add_variable(dag, name, role = "measurement")
  if (caused_by == "drug") {
    dag <- add_arrow(dag, dag$drug, name, sign = drug)
    add_arrow(dag, name, paste0(dag$event, "*"), sign = event)
  } else {
    dag <- add_arrow(dag, dag$event, name, sign = event)
    add_arrow(dag, name, paste0(dag$drug, "*"), sign = drug)
  }
}

#' Add reporting driven by suspicion
#'
#' Many reports are made because someone suspects that the drug caused the event.
#' Cases with both are then more likely to be in the database than cases with only
#' one of them, which can create or inflate a signal.
#'
#' The other reports are often made because of a suspicion too, of other drugs and
#' events. The bias is positive only if this drug and event are suspected more than
#' the others. If they are suspected less, as an unexpected reaction can be, the bias
#' is negative and can hide a signal, although [bias_paths()] lists it as positive.
#'
#' This is a collider where both causes are needed (see [add_collider()]). It is
#' not part of every DAG because reports also list drugs and events that nobody
#' linked to each other. [add_notoriety()] already includes it: if the DAG already has
#' this suspicion, it is not added again.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The name of the new variable.
#'
#' @return The DAG with the new variable and its arrows.
#' @export
#'
#' @examples
#' dag <- pv_dag("Drug A", "Bleeding") |>
#'   add_suspicion()
#' bias_paths(dag)
add_suspicion <- function(dag, name = "Suspicion") {
  existing <- dag$nodes[dag$nodes$name %in% name, ]
  if (nrow(existing) && existing$role == "reporting" && existing$selected_when == "both") {
    return(dag)
  }
  dag <- add_variable(dag, name, role = "reporting", conditioned = TRUE, selected_when = "both")
  add_arrow(dag, paste0(c(dag$drug, dag$event), "*"), name, sign = "+")
}

#' Add an indication recorded as an event
#'
#' The reason for taking a drug is sometimes recorded as if it were an adverse
#' event. For example, a report for a migraine drug may list "Headache" as an
#' event when it is the condition treated. This can create or inflate a signal,
#' even if the indication does not cause the event.
#'
#' If the indication does cause the event, use [add_confounder()] instead. If it
#' does both, add an arrow to the event with [add_arrow()].
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more indications.
#'
#' @return The DAG with the new variables and their arrows.
#' @export
#'
#' @examples
#' dag <- pv_dag("Drug A", "Headache") |>
#'   add_misrecorded_indication("Migraine")
#' bias_paths(dag)
add_misrecorded_indication <- function(dag, name) {
  dag <- add_variable(dag, name)
  dag <- add_arrow(dag, name, dag$drug, sign = "+")
  add_arrow(dag, name, paste0(dag$event, "*"), sign = "+")
}
