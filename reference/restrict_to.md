# Restrict to, exclude, stratify by or adjust for what is recorded

Four ways to condition on a measurement, such as "Migraine\*":

- `restrict_to()` keeps only the reports that record it.

- `exclude()` removes the reports that record it.

- `stratify_by()` analyses the reports with and without it separately,
  with one result for each.

- `adjust_for()` pools the reports with and without it in one adjusted
  result, for example with Mantel-Haenszel or a regression.

## Usage

``` r
restrict_to(dag, name)

exclude(dag, name)

stratify_by(dag, name)

adjust_for(dag, name)
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- name:

  Character. The names of one or more variables in the DAG.

## Value

The DAG with the variables conditioned on.

## Details

None of them is certain to remove a bias. What is recorded is usually
true, but can be wrong or lack details, such as severity: if the drug is
given to the more severe cases (channelling), a bias remains even if the
record is always true. What is not recorded may still be true, unless
its absence is "informative" (see
[`add_measurement()`](https://pvverse.github.io/PVdagger/reference/add_measurement.md)).
[`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md)
therefore keeps listing the paths through the variable that is measured,
with a note. The method most likely to reduce a bias depends on the
bias:

- Confounding by an indication or comorbidity: restrict to the reports
  that record it. Among the others, users of the drug may still have the
  indication while users of other drugs do not, so excluding, or pooling
  the strata, can even amplify the bias. Restricting can amplify it too,
  if the indication is sometimes recorded by mistake.

- Confounding by a co-prescribed drug: restrict to the reports that
  record it, or exclude them if the drug is recorded in most of the
  reports of people taking it.

- Confounding by a variable recorded reliably, such as sex: stratify or
  adjust, which keep all the reports. Stratify if the effect may differ
  between strata.

- Competition and background dilution: exclude the competitor. These
  biases come from what is recorded, so its absence is not a problem.
  Other competitors remain. If the competitor is also a confounder, see
  co-prescribed drugs above.

- Colliders and mediators: do not condition on them.

Restricting leaves fewer reports, and the results may not apply to the
others. It can also amplify masking: among the reports with an
indication, other drugs for it are more common, and if they cause the
event too, they compete more.

## References

Fusaroli M, Mitchell J, Rudolph A, Rocca E, Fusaroli R. Causal Inference
Tools for Pharmacovigilance: Using Causal Graphs to Identify and Address
Biases in Disproportionality Analysis. Drug Safety.
[doi:10.1007/s40264-025-01628-4](https://doi.org/10.1007/s40264-025-01628-4)

Fusaroli M, Sartori D, van Puijenbroek EP, Norén GN. Charting and
Sidestepping the Pitfalls of Disproportionality Analysis. Drug Safety.
[doi:10.1007/s40264-025-01604-y](https://doi.org/10.1007/s40264-025-01604-y)

## Examples

``` r
dag <- pv_dag("Drug A", "Bleeding") |>
  add_confounder("Migraine", drug = "+", event = "+") |>
  add_measurement("Migraine") |>
  add_drug_competition("Drug B")
bias_paths(dag)
#>                                                                         path
#> 1                     Drug A* <- Drug A <- Migraine -> Bleeding -> Bleeding*
#> 2 Drug A* -> Any drug reported <- Drug B* <- Drug B -> Bleeding -> Bleeding*
#>       bias note
#> 1 positive     
#> 2 negative     

# Excluding only closes the path of the competing drug
bias_paths(exclude(dag, c("Migraine*", "Drug B*")))
#>                                                     path     bias
#> 1 Drug A* <- Drug A <- Migraine -> Bleeding -> Bleeding* positive
#>                                                      note
#> 1 may be amplified: the absence of Migraine* is ambiguous

dag |>
  restrict_to("Migraine*") |>
  exclude("Drug B*") |>
  bias_paths()
#>                                                     path     bias
#> 1 Drug A* <- Drug A <- Migraine -> Bleeding -> Bleeding* positive
#>                                                                                                        note
#> 1 closed only if Migraine* is always true, and details such as severity or dose do not differ with the drug
```
