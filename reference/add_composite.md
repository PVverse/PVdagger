# Combine records

A composite is present in the reports with at least one of several
records, for example of bipolar disorder or of lithium. Restricting to
it (see
[`restrict_to()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md))
keeps more reports than restricting to one of them.

## Usage

``` r
add_composite(dag, name, of)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- name:

  Character. The name of the composite.

- of:

  Character. The names of two or more records in the DAG, such as
  "Lithium\*".

## Value

The DAG with the composite and its arrows.

## Details

Combine only records of the same variable or of its surrogates (see
[`add_surrogate()`](https://pvverse.github.io/PVdagger/reference/add_surrogate.md)),
and only if each of them is specific: the least specific one brings its
bias into the analysis. If the records are of different variables,
restricting to the composite does not tell which of them is present, and
can cause collider bias.

To exclude the reports with any of several records, give them all to
[`exclude()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md)
instead.

## Examples

``` r
dag <- pv_dag("Aripiprazole", "Impulsivity") |>
  add_confounder("Bipolar disorder", drug = "+", event = "+") |>
  add_measurement("Bipolar disorder") |>
  add_surrogate("Lithium", of = "Bipolar disorder") |>
  add_composite("Disorder or lithium", of = c("Bipolar disorder*", "Lithium*"))
bias_paths(restrict_to(dag, "Disorder or lithium"))
#>                                                                               path
#> 1 Aripiprazole* <- Aripiprazole <- Bipolar disorder -> Impulsivity -> Impulsivity*
#>       bias
#> 1 positive
#>                                                                                                                                                                                        note
#> 1 closed only if Bipolar disorder* is always true and Lithium is specific to Bipolar disorder and Lithium* is always true, and details such as severity or dose do not differ with the drug
```
