# Using PVdagger: levothyroxine and weight gain

Suppose that weight gain is reported more often with levothyroxine than
with other drugs. Does levothyroxine cause weight gain, or is there
another explanation?

This page goes from that question to an analysis, one assumption at a
time. The assumptions are simplified, to show how the package works:
they are not an assessment of levothyroxine.

## 1. Start from the question

[`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md)
takes the drug and the event.

``` r

library(PVdagger)

dag <- pv_dag("Levothyroxine", "Weight gain")
plot(dag, legend = TRUE)
```

The drawing goes from left to right:

- **Real world:** what happened to the patient. The `?` is the question.
- **Records:** what the report says, marked with a `*`. This is all that
  we can analyse.
- **Reporting:** a report has at least one drug and at least one event.

If levothyroxine and weight gain are reported together, we would like
the `?` to be the only explanation. The next steps add the others.

## 2. Add the confounders

Levothyroxine is used to treat hypothyroidism, which itself causes
weight gain. Hypothyroidism is a confounder: it makes both the drug and
the event more likely, so both arrows are `"+"`.

``` r

dag <- dag |>
  add_confounder("Hypothyroidism", drug = "+", event = "+")
plot(dag)
```

Its arrows are red because this bias is positive: it can create a signal
even if levothyroxine does not cause weight gain.
[`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md)
lists each bias, its direction and the path it follows:

``` r

bias_paths(dag)
```

| path | bias | note |
|:---|:---|:---|
| Levothyroxine\* \<- Levothyroxine \<- Hypothyroidism -\> Weight gain -\> Weight gain\* | positive |  |

Sex may be a confounder too. Women take levothyroxine more often, but
suppose that we do not know how sex affects weight gain. Leave that
arrow without a sign:

``` r

dag <- dag |>
  add_confounder("Female sex", drug = "+")
plot(dag)
```

``` r

bias_paths(dag)
```

| path | bias | note |
|:---|:---|:---|
| Levothyroxine\* \<- Levothyroxine \<- Hypothyroidism -\> Weight gain -\> Weight gain\* | positive |  |
| Levothyroxine\* \<- Levothyroxine \<- Female sex -\> Weight gain -\> Weight gain\* | unclear |  |

The arrow is marked `+/-`, and the direction of the bias is “unclear”.

## 3. Say how they are recorded

We can only use what is recorded. What a report says is usually more
reliable than what it does not say:

- **Hypothyroidism** is either recorded or not. If it is recorded, it is
  probably the reason for taking the drug. If it is not, it may still be
  the reason, and nobody wrote it down. Its absence is “ambiguous”,
  which is the default.
- **Sex** has a value for females and one for males. Someone not
  recorded as female is usually recorded as male, so the two can be
  compared. The absence of “female” is “informative”. If sex is missing,
  we know neither: keep these reports apart, and do not count them as
  male.

The problem arises when we infer one value from the absence of the
other: “no hypothyroidism” because it is not recorded, or “male” because
“female” is not recorded.

``` r

dag <- dag |>
  add_measurement("Hypothyroidism") |>
  add_measurement("Female sex", absence = "informative")
```

Liothyronine is another treatment of hypothyroidism. If the indication
is missing, a record of liothyronine can stand for it. It is a
surrogate:

``` r

dag <- dag |>
  add_surrogate("Liothyronine", of = "Hypothyroidism")
plot(dag)
```

## 4. Add the other reports

Levothyroxine is compared with all the other reports. Some
antipsychotics cause weight gain, which makes it more common among them
and can hide a signal. This is competition between drugs, and its bias
is negative, in blue:

``` r

dag <- dag |>
  add_drug_competition("Antipsychotics")
plot(dag)
```

``` r

bias_paths(dag)
```

| path | bias | note |
|:---|:---|:---|
| Levothyroxine\* \<- Levothyroxine \<- Hypothyroidism -\> Weight gain -\> Weight gain\* | positive |  |
| Levothyroxine\* \<- Levothyroxine \<- Female sex -\> Weight gain -\> Weight gain\* | unclear |  |
| Levothyroxine\* -\> Any drug reported \<- Antipsychotics\* \<- Antipsychotics -\> Weight gain -\> Weight gain\* | negative |  |

The biases go in different directions. The DAG does not say which one is
larger.

## 5. Choose the analysis

We could adjust for the recorded indication:

``` r

bias_paths(adjust_for(dag, "Hypothyroidism*"))
```

| path | bias | note |
|:---|:---|:---|
| Levothyroxine\* \<- Levothyroxine \<- Hypothyroidism -\> Weight gain -\> Weight gain\* | positive | may be amplified: the absence of Hypothyroidism\* is ambiguous, and adjusting pools the reports with and without it |
| Levothyroxine\* \<- Levothyroxine \<- Female sex -\> Weight gain -\> Weight gain\* | unclear |  |
| Levothyroxine\* -\> Any drug reported \<- Antipsychotics\* \<- Antipsychotics -\> Weight gain -\> Weight gain\* | negative |  |

The note is a warning. If no indication is recorded, people on
levothyroxine most likely have hypothyroidism anyway, while people on
other drugs most likely do not. Among these reports, levothyroxine still
comes with an unrecorded cause of weight gain, so the bias remains and
can even be larger. Adjusting pools them with the others. For a real
case, see [insulin and ischaemic
stroke](https://pvverse.github.io/PVdagger/articles/biases.html).

It is safer to keep only the reports that record the indication or its
surrogate. For the other two biases:

- Sex is recorded reliably, so the analysis can be stratified by it.
- Competition comes from what is recorded, so the reports with
  antipsychotics can be excluded.

``` r

analysis <- dag |>
  add_composite("Any sign of hypothyroidism", of = c("Hypothyroidism*", "Liothyronine*")) |>
  restrict_to("Any sign of hypothyroidism") |>
  stratify_by("Female sex*") |>
  exclude("Antipsychotics*")
plot(analysis)
```

The drawing shows which reports are kept: *only with* (gold), *only
without* (grey), or each group separately, *by stratum* (half gold).

## 6. Read what remains

``` r

bias_paths(analysis)
```

| path | bias | note |
|:---|:---|:---|
| Levothyroxine\* \<- Levothyroxine \<- Hypothyroidism -\> Weight gain -\> Weight gain\* | positive | closed only if Hypothyroidism\* is always true and Liothyronine is specific to Hypothyroidism and Liothyronine\* is always true, and details such as severity or dose do not differ with the drug |
| Levothyroxine\* \<- Levothyroxine \<- Female sex -\> Weight gain -\> Weight gain\* | unclear | closed only if Female sex\* is recorded without errors |

Competition is no longer listed. The confounders still are, each with
what would be needed to remove it:

- Hypothyroidism must be true whenever it is recorded.
- It must not be more severe in people on levothyroxine than in the
  others. If the drug is given more to severe cases, which is called
  channelling, some bias remains.
- Liothyronine must be used only for hypothyroidism. It is not: it is
  sometimes used for depression. The more this happens, the more bias
  remains, so it is worth repeating the analysis without the surrogate.
- Sex must be recorded without errors.

Restricting has a cost too. There are fewer reports, and the result is
about people with hypothyroidism, not about everyone. Other drugs for
the same disease become more common in the comparison, and can mask a
signal more.

Nothing here makes the result certain. The list depends on the
assumptions in the DAG, and a bias that we did not think of is not in
it. If the signal is still there, it has survived the explanations that
we could name and address. The DAG makes them visible, so that others
can disagree with them.

## Where to go next

- [Thinking about bias in disproportionality
  analysis](https://pvverse.github.io/PVdagger/articles/biases.html)
  goes through the main biases with real cases.
- [`?add_confounder`](https://pvverse.github.io/PVdagger/reference/add_confounder.md)
  and
  [`?add_drug_competition`](https://pvverse.github.io/PVdagger/reference/add_drug_competition.md)
  describe the other structures and biases.
- [`add_variable()`](https://pvverse.github.io/PVdagger/reference/add_variable.md)
  and
  [`add_arrow()`](https://pvverse.github.io/PVdagger/reference/add_variable.md)
  add anything that has no function of its own.
- `plot(dag, show = "causal")` draws only the real world, for a simpler
  figure.
- [Fusaroli et al.](https://doi.org/10.1007/s40264-025-01628-4) explain
  the method.
