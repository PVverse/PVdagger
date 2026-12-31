# Add confounders and mediators

A confounder affects both the drug and the event. A mediator is affected
by the drug and affects the event, so it is part of the causal effect.

## Usage

``` r
add_confounder(dag, name, drug = "", event = "")

add_mediator(dag, name, drug = "", event = "")
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The names of one or more new variables.

- drug, event:

  Character. The signs of the arrows between the variable and the drug,
  and between the variable and the event: "+", "-", "?" or "".

## Value

The DAG with the new variables and their arrows.

## Details

For other structures, or to link these variables to each other, use
[`add_variable()`](https://pvverse.github.io/pv_dagger/reference/add_variable.md)
and
[`add_arrow()`](https://pvverse.github.io/pv_dagger/reference/add_variable.md).

## Examples

``` r
pv_dag("Drug A", "Bleeding") |>
  add_confounder("Age", drug = "+", event = "+") |>
  add_mediator("Platelets", drug = "-", event = "-") |>
  add_arrow("Age", "Platelets", sign = "-")
```
