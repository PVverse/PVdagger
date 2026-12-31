# Condition on variables

Marks variables that are already in the DAG as conditioned on, for
example because the analysis is adjusted for them, stratified by them or
restricted to some of their values. They are drawn as squares.

## Usage

``` r
condition_on(dag, name)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The names of one or more variables in the DAG.

## Value

The DAG with the variables conditioned on.

## Details

Conditioning on a confounder removes the bias it causes. Conditioning on
a collider causes bias, and conditioning on a mediator hides part of the
causal effect.

## Examples

``` r
pv_dag("Drug A", "Bleeding") |>
  add_confounder("Age", drug = "+", event = "+") |>
  condition_on("Age")
```
