# Add how variables are measured

Adds, for each variable, how it is recorded in the data: "Age\*" is the
measurement of "Age". The drug and the event are always measured.

## Usage

``` r
add_measurement(dag, name, absence = c("ambiguous", "informative"))
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The names of one or more variables in the DAG.

- absence:

  Character. Whether the absence of a record is "ambiguous" or
  "informative".

## Value

The DAG with the measurements.

## Details

If something is reported, it likely happened. If it is not reported, it
may still have happened: a missing indication or concomitant drug does
not mean that there was none. The absence of such a record is
"ambiguous". It is "informative" if the variable is recorded reliably,
so that those without it can be told apart from those where it is
missing, as is often the case for sex.

## References

Fusaroli M, Mitchell J, Rudolph A, Rocca E, Fusaroli R. Causal Inference
Tools for Pharmacovigilance: Using Causal Graphs to Identify and Address
Biases in Disproportionality Analysis. Drug Safety.
[doi:10.1007/s40264-025-01628-4](https://doi.org/10.1007/s40264-025-01628-4)

## Examples

``` r
pv_dag("Drug A", "Bleeding") |>
  add_confounder(c("Migraine", "Sex")) |>
  add_measurement("Migraine") |>
  add_measurement("Sex", absence = "informative")
```
