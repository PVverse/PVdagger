#' Start a pharmacovigilance DAG
#'
#' Creates a DAG for a potential adverse drug reaction. The drug and the event
#' define the causal inquiry, and both are always measured (`*`) and reported
#' (`Rd` and `Re`). Use [add_variable()] and [add_arrow()] to extend it, and
#' `plot()` to draw it.
#'
#' `Rd` and `Re` stand for a report having at least one drug and at least one
#' event. They are drawn as rectangles, "Any drug reported" and "Any event reported",
#' because the data only contain such reports.
#'
#' @param drug,event Character. The names of the drug and of the event.
#' @param scenario Character. What to show between drug and event: "inquiry"
#'   (a question mark), "causal" (an arrow) or "non-causal" (no arrow).
#'
#' @return A `pv_dag` object: a list with a table of `nodes` and a table of
#'   `edges`.
#' @export
#'
#' @examples
#' pv_dag("Drug A", "Bleeding")
#'
#' dag <- pv_dag("Drug A", "Bleeding") |>
#'   add_variable("Age") |>
#'   add_arrow("Age", c("Drug A", "Bleeding"), sign = "+")
#' plot(dag, show = "causal")
pv_dag <- function(drug, event, scenario = c("inquiry", "causal", "non-causal")) {
  scenario <- match.arg(scenario)
  if (length(drug) != 1 || length(event) != 1) {
    stop("`drug` and `event` must each be a single name.", call. = FALSE)
  }
  dag <- structure(
    list(
      drug = drug,
      event = event,
      scenario = scenario,
      nodes = data.frame(
        name = character(), role = character(),
        conditioned = logical(), group = character(),
        selected_when = character(), absence = character(), method = character(),
        surrogate_of = character()
      ),
      edges = data.frame(from = character(), to = character(), sign = character())
    ),
    class = "pv_dag"
  )
  measured <- paste0(c(drug, event), "*")
  dag <- add_variable(dag, c(drug, event), group = "Causal Inquiry")
  dag <- add_variable(dag, measured, role = "measurement", group = "Causal Inquiry")
  dag <- add_variable(dag, c("Rd", "Re"), role = "reporting", conditioned = TRUE)
  dag <- add_arrow(dag, c(drug, event), measured, sign = "+")
  dag <- add_arrow(dag, measured, c("Rd", "Re"), sign = "+")
  if (scenario != "non-causal") {
    dag <- add_arrow(dag, drug, event, sign = if (scenario == "inquiry") "?" else "")
  }
  dag
}

#' Add variables and arrows to a DAG
#'
#' @param dag A DAG created with [pv_dag()].
#' @param name Character. The names of one or more new variables.
#' @param role Character. "construct" for a variable in the real world,
#'   "measurement" for how it is recorded, or "reporting" for the reporting
#'   process.
#' @param conditioned Logical. Whether the variable is conditioned on. If so, it
#'   is drawn as a rectangle.
#' @param group Character. The title of a box to draw the variables in. By
#'   default they are not in a box.
#' @param selected_when Character. For a collider that is conditioned on, whether
#'   "either" of its causes is enough to be selected, or "both" are needed. This
#'   sets the direction of the bias; see [add_collider()].
#' @param from,to Character. The variables that the arrows start from and point
#'   to. They must already be in the DAG.
#' @param sign Character. "+" or "-" for the direction of the effect, "?" for an
#'   effect in question, or "" for no sign. Use "+" or "-" only if the effect has
#'   the same direction throughout: if it rises and then falls, for example with age,
#'   the direction of the bias can be wrong.
#'
#' @return The DAG with the new variables or arrows.
#' @export
#'
#' @examples
#' # M-bias: hospitalisation is conditioned on
#' pv_dag("Drug A", "Bleeding", scenario = "non-causal") |>
#'   add_variable(c("Frailty", "Genetics")) |>
#'   add_variable("Hospitalised", conditioned = TRUE) |>
#'   add_arrow("Frailty", c("Drug A", "Hospitalised"), sign = "+") |>
#'   add_arrow("Genetics", c("Bleeding", "Hospitalised"), sign = "+")
add_variable <- function(dag, name, role = c("construct", "measurement", "reporting"),
                         conditioned = FALSE, group = "",
                         selected_when = c("either", "both")) {
  role <- match.arg(role)
  selected_when <- match.arg(selected_when)
  all_names <- c(dag$nodes$name, name)
  if (anyDuplicated(all_names)) {
    stop("Already in the DAG: ", toString(unique(all_names[duplicated(all_names)])), ".", call. = FALSE)
  }
  # Set by add_measurement(), by restrict_to() and the other methods, and by
  # add_surrogate()
  absence <- "ambiguous"
  method <- surrogate_of <- ""
  dag$nodes <- rbind(dag$nodes, data.frame(
    name, role, conditioned, group, selected_when, absence, method, surrogate_of
  ))
  dag
}

#' @rdname add_variable
#' @export
add_arrow <- function(dag, from, to, sign = "") {
  unknown <- setdiff(c(from, to), dag$nodes$name)
  if (length(unknown)) {
    stop("Not in the DAG: ", toString(unknown), ". Use add_variable() first.", call. = FALSE)
  }
  if (!all(sign %in% c("+", "-", "?", ""))) {
    stop("`sign` must be \"+\", \"-\", \"?\" or \"\".", call. = FALSE)
  }
  dag$edges <- rbind(dag$edges, data.frame(from, to, sign))
  if (anyDuplicated(dag$edges[c("from", "to")])) {
    stop("There is already an arrow between these variables.", call. = FALSE)
  }
  if (has_cycle(dag$edges)) {
    stop("This arrow would create a cycle.", call. = FALSE)
  }
  dag
}

# Repeatedly drop arrows from variables that nothing points to: only a cycle is left
has_cycle <- function(edges) {
  while (nrow(edges) > 0) {
    keep <- edges$from %in% edges$to
    if (all(keep)) {
      return(TRUE)
    }
    edges <- edges[keep, ]
  }
  FALSE
}

#' Draw a pharmacovigilance DAG
#'
#' Arrows that cause bias are crimson if the bias is positive and blue if it is
#' negative (see [bias_paths()]). Black arrows are causal, always in the DAG, not
#' causing bias, or causing bias in an unclear direction. An arrow on several
#' biasing paths takes the colour of the shortest one.
#'
#' Arrows with no sign are marked "+/-". The "+" of the arrows to `Rd` and `Re` is
#' not drawn, as reporting a drug always means that a drug is reported.
#'
#' Variables that are conditioned on are rectangles. They are gold and say "only
#' with" after [restrict_to()], grey and "only without" after [exclude()], half
#' gold and "by stratum" after [stratify_by()], and pale gold and "adjusted" after
#' [adjust_for()].
#'
#' @param x A DAG created with [pv_dag()].
#' @param show Character. How much to draw: "causal" for the constructs only,
#'   "measurement" to add how they are measured, or "reporting" (the default)
#'   for everything.
#' @param rankdir Character. The direction of the layout: "LR" for left to right
#'   or "TB" for top to bottom.
#' @param legend Logical. Whether to add a legend of the colours and shapes drawn.
#' @param ... Not used.
#'
#' @return `plot()` returns the drawing, a `DiagrammeR` widget.
#' @export
#'
#' @examples
#' plot(pv_dag("Drug A", "Bleeding"), show = "measurement")
#' plot(pv_dag("Drug A", "Bleeding"), legend = TRUE)
plot.pv_dag <- function(x, show = c("reporting", "measurement", "causal"), rankdir = "LR",
                        legend = FALSE, ...) {
  grViz(as_dot(x, match.arg(show), rankdir, legend))
}

#' @export
print.pv_dag <- function(x, ...) {
  print(plot(x))
  invisible(x)
}

# How restrict_to(), exclude(), stratify_by() and adjust_for() change the look of the nodes
method_style <- function(nodes) {
  text <- c(
    restrict = "only with", exclude = "only without",
    stratify = "by stratum", adjust = "adjusted"
  )
  fill <- c(
    restrict = "fillcolor = gold", exclude = "fillcolor = lightgrey",
    stratify = "style = striped, fillcolor = 'gold:white'",
    adjust = "fillcolor = lightgoldenrod1"
  )
  ifelse(nodes$method == "", "", paste0(
    ", label = '", escape_quotes(nodes$name), "\\n", text[nodes$method], "', ", fill[nodes$method]
  ))
}

# A table of the symbols that are in the drawing, as an HTML-like label
legend_node <- function(nodes, edges) {
  surrogate <- nodes$surrogate_of != ""
  circle <- "&#9679;"
  square <- "&#9633;"
  arrow <- "&#8594;"
  rows <- as.data.frame(rbind(
    c(circle, "brown", "Real world", any(nodes$role == "construct" & !surrogate)),
    c(circle, "peru", "Surrogate", any(surrogate)),
    c(circle, "orange", "Record", any(nodes$role == "measurement")),
    c(circle, "pink", "Reporting process", any(nodes$role == "reporting")),
    c(square, "black", "Conditioned on", any(nodes$conditioned)),
    c(arrow, "crimson", "Positive bias", "crimson" %in% edges$color),
    c(arrow, "blue", "Negative bias", "blue" %in% edges$color),
    c(arrow, "black", "No bias, or unclear direction", "black" %in% edges$color),
    c("?", "black", "Effect in question", "?" %in% edges$sign),
    c("+/-", "black", "No sign given", "+/-" %in% edges$sign)
  ))
  names(rows) <- c("symbol", "color", "text", "drawn")
  rows <- rows[rows$drawn == "TRUE", ]
  paste0(
    "'legend of the DAG' [shape = plaintext, style = solid, label = <",
    "<TABLE BORDER='1' COLOR='lightgrey' CELLBORDER='0' CELLSPACING='0'>",
    "<TR><TD COLSPAN='2' ALIGN='LEFT'><B>Legend</B></TD></TR>",
    paste0(
      "<TR><TD><FONT COLOR='", rows$color, "'><B>", rows$symbol, "</B></FONT></TD>",
      "<TD ALIGN='LEFT'>", rows$text, "</TD></TR>",
      collapse = ""
    ),
    "</TABLE>>]"
  )
}

# Translate a DAG into Graphviz code
as_dot <- function(dag, show, rankdir, legend = FALSE) {
  quoted <- function(x) paste0("'", escape_quotes(x), "'")
  same_rank <- function(x) {
    if (length(x)) paste0("{ rank = same; ", paste(quoted(x), collapse = "; "), " }")
  }

  layers <- c("construct", "measurement", "reporting")
  shown <- layers[seq_len(match(show, c("causal", "measurement", "reporting")))]
  nodes <- dag$nodes[dag$nodes$role %in% shown, ]
  edges <- dag$edges
  edges$color <- edge_colors(dag)
  reporting <- dag$nodes$name[dag$nodes$role == "reporting"]
  edges$style <- ifelse(edges$from %in% reporting | edges$to %in% reporting, "dashed", "solid")
  if (dag$scenario == "non-causal") {
    # An invisible arrow keeps the event to the right of the drug
    edges <- rbind(edges, data.frame(
      from = dag$drug, to = dag$event, sign = "", color = "black", style = "invis"
    ))
  }
  edges <- edges[edges$from %in% nodes$name & edges$to %in% nodes$name, ]
  unsigned <- edges$sign == "" & !(edges$from == dag$drug & edges$to == dag$event)
  obvious <- edges$sign == "+" & edges$to %in% c("Rd", "Re")
  edges$sign <- ifelse(unsigned, "+/-", ifelse(obvious, "", edges$sign))

  colors <- c(construct = "brown", measurement = "orange", reporting = "pink")
  node_lines <- paste0(
    quoted(nodes$name), " [shape = ", ifelse(nodes$conditioned, "box", "ellipse"),
    ", color = ", ifelse(nodes$surrogate_of == "", colors[nodes$role], "peru"),
    method_style(nodes),
    ifelse(nodes$name == "Rd", ", label = 'Any drug\\nreported'", ""),
    ifelse(nodes$name == "Re", ", label = 'Any event\\nreported'", ""), "]"
  )
  edge_lines <- paste0(
    quoted(edges$from), " -> ", quoted(edges$to), " [headlabel = ", quoted(edges$sign),
    ", color = ", edges$color, ", style = ", edges$style, "]"
  )
  boxes <- setdiff(unique(nodes$group), "")
  box_lines <- vapply(seq_along(boxes), function(i) {
    paste0(
      "subgraph cluster_", i, " { style = bold; labeljust = r; color = ",
      if (i == 1) "lemonchiffon1" else "lightgrey", "; label = ", quoted(boxes[i]), ";\n",
      paste(node_lines[nodes$group == boxes[i]], collapse = "\n"), " }"
    )
  }, character(1))

  paste(c(
    "digraph DAG {",
    paste0("graph [layout = dot, newrank = true, rankdir = ", rankdir, "]"),
    "node [style = filled, fillcolor = white, penwidth = 3]",
    "edge [labeldistance = 2.2]",
    box_lines,
    node_lines[nodes$group == ""],
    edge_lines,
    same_rank(nodes$name[nodes$role == "measurement" & endsWith(nodes$name, "*")]),
    same_rank(intersect(c("Rd", "Re"), nodes$name)),
    if (legend) legend_node(nodes, edges[edges$style != "invis", ]),
    "}"
  ), collapse = "\n")
}
