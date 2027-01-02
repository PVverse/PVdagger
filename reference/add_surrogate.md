# Add a surrogate

A surrogate stands for a variable that is hard to observe or often not
recorded. For example, the use of lithium can stand for bipolar
disorder.

## Usage

``` r
add_surrogate(dag, name, of)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- name:

  Character. The names of one or more surrogates.

- of:

  Character. The variable in the DAG that they stand for.

## Value

The DAG with the surrogates, their measurements and their arrows.

## Details

Restricting to the reports that record the surrogate can reduce the bias
caused by the variable it stands for, but removes it only if nobody
without that variable has the surrogate. Even a few exceptions leave
bias, and with more of them it can be larger than without restricting.
The absence of the surrogate says little, so do not exclude, stratify by
or adjust for it (see
[`restrict_to()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md)).

## Examples

``` r
dag <- pv_dag("Aripiprazole", "Impulsivity") |>
  add_confounder("Bipolar disorder", drug = "+", event = "+") |>
  add_surrogate("Lithium", of = "Bipolar disorder")
bias_paths(dag)
#>                                                                               path
#> 1 Aripiprazole* <- Aripiprazole <- Bipolar disorder -> Impulsivity -> Impulsivity*
#>       bias note
#> 1 positive     
bias_paths(restrict_to(dag, "Lithium*"))
#>                                                                               path
#> 1 Aripiprazole* <- Aripiprazole <- Bipolar disorder -> Impulsivity -> Impulsivity*
#>       bias
#> 1 positive
#>                                                                                                                                                   note
#> 1 closed only if Lithium is specific to Bipolar disorder and Lithium* is always true, and details such as severity or dose do not differ with the drug
```
