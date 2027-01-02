# Add factors that affect reporting

A reporting factor makes the drug and the event more, or less, likely to
be recorded, whether or not they occurred. Examples are the calendar
year, the country and the type of reporter.

## Usage

``` r
add_reporting_factor(dag, name, drug = "", event = "")

add_notoriety(dag, name = "Notoriety")
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md).

- name:

  Character. The names of one or more new variables.

- drug, event:

  Character. The signs of the arrows from the factor to the measured
  drug and to the measured event: "+", "-", "?" or "".

## Value

The DAG with the new variables and their arrows. `add_notoriety()` also
adds "Suspicion" and "Prompted report", unless they are already in the
DAG.

## Details

Notoriety, such as media attention to a possible reaction, does not act
on the drug and the event separately, but on the two together, in two
ways:

- It raises the suspicion that the drug caused the event, so people who
  have both are more likely to be reported (see
  [`add_suspicion()`](https://pvverse.github.io/PVdagger/reference/add_suspicion.md)).

- It prompts reports that mention both, even if they did not occur or
  nobody would have linked them.

Both can create or inflate a signal. Stratifying by the attention is not
enough, as the reports made after it are still biased. To describe an
analysis of the earlier reports only, use
[`exclude()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md)
on the notoriety.

This differs from Fusaroli et al. (2025) and from
[`create_dag()`](https://pvverse.github.io/PVdagger/reference/create_dag.md)
in how the bias is drawn, not in how to address it: the advice is still
to use the earlier reports. There, notoriety is a common cause of the
two records, as in `add_reporting_factor()`, and that DAG alone would
suggest that the later reports can be used too, if analysed separately.
Here, the DAG agrees with the advice.

The reports themselves can also create the attention, when an excess is
noticed. This cannot be drawn, as it would be a cycle. The reports that
raised the attention then show a signal even if it was due to chance, so
look for other data to confirm it.

## References

Fusaroli M, Mitchell J, Rudolph A, Rocca E, Fusaroli R. Causal Inference
Tools for Pharmacovigilance: Using Causal Graphs to Identify and Address
Biases in Disproportionality Analysis. Drug Safety.
[doi:10.1007/s40264-025-01628-4](https://doi.org/10.1007/s40264-025-01628-4)

## Examples

``` r
pv_dag("Drug A", "Bleeding") |>
  add_reporting_factor("Year", drug = "+", event = "-") |>
  add_notoriety("Media attention")
```
