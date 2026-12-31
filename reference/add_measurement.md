# Add how variables are measured

Adds, for each variable, how it is recorded in the data: "Age\*" is the
measurement of "Age". The drug and the event are always measured.

## Usage

``` r
add_measurement(dag, name)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The names of one or more variables in the DAG.

## Value

The DAG with the measurements.

## Examples

``` r
pv_dag("Drug A", "Bleeding") |>
  add_confounder("Age", drug = "+", event = "+") |>
  add_measurement("Age")
```
