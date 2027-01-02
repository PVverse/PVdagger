# Add a collider

A collider is affected by both the drug and the event. Conditioning on
it, for example by only studying hospitalised patients, creates an
association between them even if the drug has no effect.

## Usage

``` r
add_collider(
  dag,
  name,
  drug = "",
  event = "",
  selected_when = c("either", "both"),
  conditioned = TRUE
)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- name:

  Character. The names of one or more new variables.

- drug, event:

  Character. The signs of the arrows between the variable and the drug,
  and between the variable and the event: "+", "-", "?" or "".

- selected_when:

  Character. Whether "either" the drug or the event is enough to be
  selected, or "both" are needed.

- conditioned:

  Logical. Whether the collider is conditioned on. If not, it does not
  cause bias.

## Value

The DAG with the new variables and their arrows.

## Details

The direction of this bias depends on what leads to selection. Suppose
that the drug and the event both make selection more likely:

- "either": one of them is enough. Among those selected, people without
  the drug tend to have the event, so the association is negative. This
  is also how other drugs and events in a report compete with those of
  interest.

- "both": they are mostly selected when they occur together, so the
  association is positive. For example, reports made because someone
  suspects that the drug caused the event.

If each multiplies the chance of selection, whether or not the other is
there, there is no bias among those selected. Excluding them instead
(see
[`exclude()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md))
does not simply reverse the bias: see
[`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md).

## Examples

``` r
pv_dag("Drug A", "Bleeding") |>
  add_collider("Hospitalised", drug = "+", event = "+")

pv_dag("Drug A", "Bleeding") |>
  add_collider("Suspicion", drug = "+", event = "+", selected_when = "both")
```
