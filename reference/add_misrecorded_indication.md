# Add an indication recorded as an event

The reason for taking a drug is sometimes recorded as if it were an
adverse event. For example, a report for a migraine drug may list
"Headache" as an event when it is the condition treated. This can create
or inflate a signal, even if the indication does not cause the event.

## Usage

``` r
add_misrecorded_indication(dag, name)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The names of one or more indications.

## Value

The DAG with the new variables and their arrows.

## Details

If the indication does cause the event, use
[`add_confounder()`](https://pvverse.github.io/pv_dagger/reference/add_confounder.md)
instead. If it does both, add an arrow to the event with
[`add_arrow()`](https://pvverse.github.io/pv_dagger/reference/add_variable.md).

## Examples

``` r
dag <- pv_dag("Drug A", "Headache") |>
  add_misrecorded_indication("Migraine")
bias_paths(dag)
#>                                         path     bias note
#> 1 Drug A* <- Drug A <- Migraine -> Headache* positive     
```
