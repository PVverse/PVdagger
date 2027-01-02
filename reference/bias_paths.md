# List the biases in a DAG

Finds the paths that create an association between the measured drug and
the measured event other than the causal effect, and the direction of
each.

## Usage

``` r
bias_paths(dag, all = FALSE)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- all:

  Logical. By default, a path is listed only if it is the shortest one
  through at least one of its arrows, other than those between two
  variables of the reporting process, such as from notoriety to
  suspicion. If `TRUE`, all of them are listed, including those only
  open in strict d-separation.

## Value

A data frame with one row per path, from the shortest, and its `bias`:
"positive", "negative" or "unclear". If the analysis conditions on the
record of a variable on the path, the `note` says when this would close
it, or why it does not (see
[`restrict_to()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md)).

## Details

A path causes bias if it is open: every collider on it is conditioned
on, directly or through one of its consequences, and nothing else on it
is.

The signs along the path are multiplied, and reversed for each collider
where "either" cause is enough to be selected (see
[`add_collider()`](https://pvverse.github.io/PVdagger/reference/add_collider.md)),
or where "both" are needed and the reports with the collider are
excluded. A "positive" bias can create or inflate a signal and a
"negative" one can hide it. The direction is "unclear" if an arrow has
no sign, if the analysis is stratified by a collider or adjusted for it,
or if it excludes a collider where "either" cause is enough: the
direction then depends on how much more likely selection is with both
causes than with one. The DAG says nothing about the size of a bias, or
about which one prevails when they oppose each other.

`Rd` ("Any drug reported") and `Re` ("Any event reported") mean that a
report has at least one drug and at least one event, so the drugs, and
the events, reported compete with each other. By default, this is the
only bias they cause. In strict d-separation they would also open every
collider that affects reporting.

Reports are often incomplete or wrong, so conditioning on a record, such
as "Migraine\*", never removes the paths through the variable it
measures. They stay in the list, with a `note` on what would be needed
to close them. A path that is not listed is closed if the DAG is right,
which does not mean that the reports are free from bias. An empty list
is about false signals: if the drug does have an effect, its size can
still be wrong, for example because of random errors in the records.

## Examples

``` r
dag <- pv_dag("Drug A", "Bleeding") |>
  add_confounder("Age", drug = "+", event = "+") |>
  add_collider("Suspicion", drug = "+", event = "+", selected_when = "both")
bias_paths(dag)
#>                                                      path     bias note
#> 1       Drug A* <- Drug A <- Age -> Bleeding -> Bleeding* positive     
#> 2 Drug A* <- Drug A -> Suspicion <- Bleeding -> Bleeding* positive     

# Adjusting for age
bias_paths(condition_on(dag, "Age"))
#>                                                      path     bias note
#> 1 Drug A* <- Drug A -> Suspicion <- Bleeding -> Bleeding* positive     
```
