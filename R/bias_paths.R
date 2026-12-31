#' List the biases in a DAG
#'
#' Finds the paths that create an association between the measured drug and the
#' measured event other than the causal effect, and the direction of each.
#'
#' A path causes bias if it is open: every collider on it is conditioned on,
#' directly or through one of its consequences, and nothing else on it is.
#'
#' The signs along the path are multiplied, and reversed for each collider where
#' "either" cause is enough to be selected (see [add_collider()]), and again if
#' the reports with the collider are excluded. A "positive"
#' bias can create or inflate a signal and a "negative" one can hide it. The
#' direction is "unclear" if an arrow has no sign, or if the analysis is stratified
#' by a collider. The DAG says nothing about the
#' size of a bias, or about which one prevails when they oppose each other.
#'
#' `Rd` and `Re` mean that a report has at least one drug and at least one event,
#' so the drugs, and the events, reported compete with each other. By default,
#' this is the only bias they cause. In strict d-separation they would also open
#' every collider that affects reporting.
#'
#' @param dag A DAG created with [pv_dag()].
#' @param all Logical. By default, a path is listed only if it is the shortest one
#'   through at least one of its arrows. If `TRUE`, all of them are listed,
#'   including those only open in strict d-separation.
#'
#' @return A data frame with one row per path, from the shortest, and its `bias`:
#'   "positive", "negative" or "unclear". If the analysis conditions on a record
#'   that does not remove the bias, the `note` says why (see [restrict_to()]).
#' @export
#'
#' @examples
#' dag <- pv_dag("Drug A", "Bleeding") |>
#'   add_confounder("Age", drug = "+", event = "+") |>
#'   add_collider("Suspicion", drug = "+", event = "+", selected_when = "both")
#' bias_paths(dag)
#'
#' # Adjusting for age
#' bias_paths(condition_on(dag, "Age"))
bias_paths <- function(dag, all = FALSE) {
  paths <- find_paths(dag, strict = all)$biasing
  if (!all) {
    paths <- main_paths(dag, paths)
  }
  data.frame(
    path = vapply(paths, path_text, character(1), dag = dag),
    bias = vapply(paths, path_direction, character(1), dag = dag),
    note = vapply(paths, path_note, character(1), dag = dag)
  )
}

# Paths are vectors of row numbers in dag$edges, starting from the measured drug

# Open paths between the measured drug and event, split into causal and biasing
find_paths <- function(dag, strict = FALSE) {
  paths <- open_paths(
    dag$edges,
    conditioned = known_names(dag),
    start = paste0(dag$drug, "*"),
    end = paste0(dag$event, "*"),
    direct = if (strict) character() else c("Rd", "Re")
  )
  paths <- paths[order(lengths(paths))]
  causal <- vapply(paths, is_causal, logical(1), dag = dag)
  list(causal = paths[causal], biasing = paths[!causal])
}

# Those in `direct` only open the paths that collide there, not further upstream
open_paths <- function(edges, conditioned, start, end, direct = character()) {
  open_colliders <- setdiff(conditioned, direct)
  while (length(causes <- setdiff(edges$from[edges$to %in% open_colliders], open_colliders))) {
    open_colliders <- c(open_colliders, causes)
  }
  open_colliders <- union(open_colliders, conditioned)

  found <- list()
  walk <- function(node, path, visited) {
    if (node == end) {
      found[[length(found) + 1]] <<- path
      return(invisible())
    }
    for (edge in which(edges$from == node | edges$to == node)) {
      following <- if (edges$from[edge] == node) edges$to[edge] else edges$from[edge]
      if (following %in% visited) next
      if (length(path)) {
        is_collider <- edges$to[path[length(path)]] == node && edges$to[edge] == node
        is_open <- if (is_collider) node %in% open_colliders else !node %in% conditioned
        if (!is_open) next
      }
      walk(following, c(path, edge), c(visited, following))
    }
  }
  walk(start, integer(), start)
  found
}

path_nodes <- function(dag, path) {
  nodes <- paste0(dag$drug, "*")
  for (edge in path) {
    ends <- c(dag$edges$from[edge], dag$edges$to[edge])
    nodes <- c(nodes, setdiff(ends, nodes[length(nodes)]))
  }
  nodes
}

# drug* <- drug -> ... -> event -> event*
is_causal <- function(dag, path) {
  nodes <- path_nodes(dag, path)
  nodes[2] == dag$drug && nodes[length(nodes) - 1] == dag$event &&
    identical(dag$edges$to[path[-1]], nodes[-(1:2)])
}

path_text <- function(dag, path) {
  nodes <- path_nodes(dag, path)
  arrows <- ifelse(dag$edges$to[path] == nodes[-1], " -> ", " <- ")
  paste0(nodes[1], paste0(arrows, nodes[-1], collapse = ""))
}

path_direction <- function(dag, path) {
  signs <- dag$edges$sign[path]
  if (!all(signs %in% c("+", "-"))) {
    return("unclear")
  }
  targets <- dag$edges$to[path]
  colliders <- targets[duplicated(targets)]
  either <- dag$nodes$selected_when[match(colliders, dag$nodes$name)] == "either"
  excluded <- vapply(colliders, is_excluded, logical(1), dag = dag)
  if (anyNA(excluded)) {
    return("unclear")
  }
  if ((sum(signs == "-") + sum(either) + sum(excluded)) %% 2 == 0) "positive" else "negative"
}

# The variables on the path, other than colliders, with a record that is conditioned
# on but does not tell whether they are present
path_note <- function(dag, path) {
  targets <- dag$edges$to[path]
  colliders <- targets[duplicated(targets)]
  measured <- paste0(setdiff(path_nodes(dag, path), c(core_names(dag), colliders)), "*")
  records <- dag$nodes[dag$nodes$name %in% measured & dag$nodes$conditioned &
    dag$nodes$method != "restrict" & dag$nodes$absence == "ambiguous", ]
  if (nrow(records) == 0) {
    return("")
  }
  paste0(
    "may be amplified: the absence of ", records$name, " is ambiguous",
    ifelse(records$method == "stratify", ", so use only the stratum that records it", ""),
    collapse = "; "
  )
}

# Whether a collider is open because it, or a consequence of it, is excluded. The
# bias is then reversed. NA if the strata have opposite biases
is_excluded <- function(dag, collider) {
  consequences <- collider
  while (length(more <- setdiff(dag$edges$to[dag$edges$from %in% consequences], consequences))) {
    consequences <- c(consequences, more)
  }
  opened_by <- dag$nodes$conditioned & dag$nodes$name %in% setdiff(consequences, c("Rd", "Re"))
  method <- unique(dag$nodes$method[opened_by] == "exclude")
  if (any(dag$nodes$method[opened_by] == "stratify") || length(method) > 1) {
    return(NA)
  }
  isTRUE(method)
}

# Keep the paths that are the shortest through at least one arrow, ignoring the
# arrows that are always in the DAG
main_paths <- function(dag, paths) {
  is_main <- vapply(paths, function(path) {
    any(vapply(setdiff(path, core_edges(dag)), function(edge) {
      through <- vapply(paths, function(other) edge %in% other, logical(1))
      length(path) == min(lengths(paths[through]))
    }, logical(1)))
  }, logical(1))
  paths[is_main]
}

core_edges <- function(dag) {
  which(dag$edges$from %in% core_names(dag) & dag$edges$to %in% core_names(dag))
}

core_names <- function(dag) {
  c(dag$drug, dag$event, paste0(c(dag$drug, dag$event), "*"), "Rd", "Re")
}

# An arrow takes the colour of the shortest biasing path through it. It is black if
# it is a core or causal arrow, or if equally short paths have different directions
edge_colors <- function(dag) {
  paths <- find_paths(dag)
  colors <- ifelse(dag$edges$sign == "?", "lightgrey", "black")
  for (edge in setdiff(unlist(paths$biasing), c(core_edges(dag), unlist(paths$causal)))) {
    through <- Filter(function(path) edge %in% path, paths$biasing)
    shortest <- through[lengths(through) == min(lengths(through))]
    direction <- unique(vapply(shortest, path_direction, character(1), dag = dag))
    if (identical(direction, "positive")) colors[edge] <- "crimson"
    if (identical(direction, "negative")) colors[edge] <- "blue"
  }
  colors
}
