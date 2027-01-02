# Add variables and arrows to a DAG

Add variables and arrows to a DAG

## Usage

``` r
add_variable(
  dag,
  name,
  role = c("construct", "measurement", "reporting"),
  conditioned = FALSE,
  group = "",
  selected_when = c("either", "both")
)

add_arrow(dag, from, to, sign = "")
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- name:

  Character. The names of one or more new variables.

- role:

  Character. "construct" for a variable in the real world, "measurement"
  for how it is recorded, or "reporting" for the reporting process.

- conditioned:

  Logical. Whether the variable is conditioned on. If so, it is drawn as
  a rectangle.

- group:

  Character. The title of a box to draw the variables in. By default
  they are not in a box.

- selected_when:

  Character. For a collider that is conditioned on, whether "either" of
  its causes is enough to be selected, or "both" are needed. This sets
  the direction of the bias; see
  [`add_collider()`](https://pvverse.github.io/PVdagger/reference/add_collider.md).

- from, to:

  Character. The variables that the arrows start from and point to. They
  must already be in the DAG.

- sign:

  Character. "+" or "-" for the direction of the effect, "?" for an
  effect in question, or "" for no sign. Use "+" or "-" only if the
  effect has the same direction throughout: if it rises and then falls,
  for example with age, the direction of the bias can be wrong.

## Value

The DAG with the new variables or arrows.

## Examples

``` r
# M-bias: hospitalisation is conditioned on
pv_dag("Drug A", "Bleeding", scenario = "non-causal") |>
  add_variable(c("Frailty", "Genetics")) |>
  add_variable("Hospitalised", conditioned = TRUE) |>
  add_arrow("Frailty", c("Drug A", "Hospitalised"), sign = "+") |>
  add_arrow("Genetics", c("Bleeding", "Hospitalised"), sign = "+")
```
