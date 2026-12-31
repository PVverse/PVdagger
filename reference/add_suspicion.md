# Add reporting driven by suspicion

Many reports are made because someone suspects that the drug caused the
event. Cases with both are then more likely to be in the database than
cases with only one of them, which can create or inflate a signal.

## Usage

``` r
add_suspicion(dag, name = "Suspicion")
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The name of the new variable.

## Value

The DAG with the new variable and its arrows.

## Details

This is a collider where both causes are needed (see
[`add_collider()`](https://pvverse.github.io/pv_dagger/reference/add_collider.md)).
It is not part of every DAG because reports also list drugs and events
that nobody linked to each other.

## Examples

``` r
dag <- pv_dag("Drug A", "Bleeding") |>
  add_suspicion()
bias_paths(dag)
#>                                path     bias note
#> 1 Drug A* -> Suspicion <- Bleeding* positive     
```
