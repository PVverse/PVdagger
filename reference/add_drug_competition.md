# Add biases from the other reports in the database

Drugs and events are compared with the rest of the database, which only
contains reports with at least one drug and one event. Other drugs and
events therefore compete with those of interest to be in a report.

## Usage

``` r
add_drug_competition(dag, name)

add_event_competition(dag, name)

add_background_dilution(dag, drug, event)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The names of one or more competing drugs, or events.

- drug, event:

  Character. The names of the other drug and of the event that it
  causes.

## Value

The DAG with the new variables, their measurements and their arrows.

## Details

- Drug competition: another drug that causes the event makes the event
  common in the background, and can hide a signal.

- Event competition: another event that the drug causes takes up its
  reports, and can hide a signal.

- Background dilution: another drug that causes another event makes the
  event of interest rare in the background, and can inflate a signal.

To see the effect of removing the reports with a competitor, use
[`exclude()`](https://pvverse.github.io/pv_dagger/reference/restrict_to.md)
on its measurement.

## Examples

``` r
dag <- pv_dag("Drug A", "Bleeding") |>
  add_drug_competition("Drug B") |>
  add_event_competition("Rash") |>
  add_background_dilution("Drug C", "Nausea")
bias_paths(dag)
#>                                                                                                        path
#> 1                                     Drug A* <- Drug A -> Rash -> Rash* -> Any event reported <- Bleeding*
#> 2                                Drug A* -> Any drug reported <- Drug B* <- Drug B -> Bleeding -> Bleeding*
#> 3 Drug A* -> Any drug reported <- Drug C* <- Drug C -> Nausea -> Nausea* -> Any event reported <- Bleeding*
#>       bias note
#> 1 negative     
#> 2 negative     
#> 3 positive     

# Without the reports of Drug B
bias_paths(exclude(dag, "Drug B*"))
#>                                                                                                        path
#> 1                                     Drug A* <- Drug A -> Rash -> Rash* -> Any event reported <- Bleeding*
#> 2 Drug A* -> Any drug reported <- Drug C* <- Drug C -> Nausea -> Nausea* -> Any event reported <- Bleeding*
#>       bias note
#> 1 negative     
#> 2 positive     
```
