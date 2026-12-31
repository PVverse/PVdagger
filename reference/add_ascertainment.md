# Add ascertainment bias

The drug can affect how well the event is recorded, for example if
patients taking it are monitored more closely. In the same way, the
event can affect how well the drug is recorded, for example if it
prompts questions about drug use.

## Usage

``` r
add_ascertainment(
  dag,
  caused_by = c("drug", "event"),
  drug = "+",
  event = "+",
  name = "Ascertainment"
)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- caused_by:

  Character. Whether the "drug" affects how the event is recorded, or
  the "event" affects how the drug is recorded.

- drug, event:

  Character. The signs of the arrow on the side of the drug and of the
  arrow on the side of the event: "+", "-", "?" or "".

- name:

  Character. The name of the new variable.

## Value

The DAG with the new variable and its arrows.

## Examples

``` r
# Patients taking the drug are monitored more closely
pv_dag("Drug A", "Bleeding") |>
  add_ascertainment(caused_by = "drug", name = "Monitoring")
```
