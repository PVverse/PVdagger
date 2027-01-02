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
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- name:

  Character. The name of the new variable.

## Value

The DAG with the new variable and its arrows.

## Details

The other reports are often made because of a suspicion too, of other
drugs and events. The bias is positive only if this drug and event are
suspected more than the others. If they are suspected less, as an
unexpected reaction can be, the bias is negative and can hide a signal,
although
[`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md)
lists it as positive.

This is a collider where both causes are needed (see
[`add_collider()`](https://pvverse.github.io/PVdagger/reference/add_collider.md)).
It is not part of every DAG because reports also list drugs and events
that nobody linked to each other.
[`add_notoriety()`](https://pvverse.github.io/PVdagger/reference/add_reporting_factor.md)
already includes it: if the DAG already has this suspicion, it is not
added again.

## Examples

``` r
dag <- pv_dag("Drug A", "Bleeding") |>
  add_suspicion()
bias_paths(dag)
#>                                path     bias note
#> 1 Drug A* -> Suspicion <- Bleeding* positive     
```
