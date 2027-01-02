# Seeing the biases in simulated reports

With real reports, we never know for certain whether an analysis removed
a bias, because we do not know the truth. In a simulation we decide the
truth, so we can check.

Each case has the same steps: assume the truth, draw the DAG, ask
[`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md)
what to expect, simulate the reports, and compare the analyses.

**All the numbers here are invented.** They show what can happen, not
how large a bias is in a real database. Change them and run the code
again to see what depends on them.

``` r

library(PVdagger)
```

## The tools

`yes()` decides at random who has something, given the chance of each
person. `ror()` counts the reports and gives the reporting odds ratio
with its 95% confidence interval, calculated with the
[pvda](https://cran.r-project.org/package=pvda) package. It is 1 if the
event is reported as often with the drug as with the others.

``` r

set.seed(1)
n <- 1e6 # reports

yes <- function(chance) runif(n) < chance

ror <- function(drug, event, keep = TRUE) {
  x <- table(drug[keep], event[keep])
  result <- pvda::ror(a = x[2, 2], b = x[2, 1], c = x[1, 2], d = x[1, 1])
  data.frame(
    cases = x[2, 2], ROR = round(result$ror, 2),
    CI = sprintf("%.2f to %.2f", result$ror2.5, result$ror97.5)
  )
}
```

## An indication that is not always recorded

**The truth.** The drug has no effect on the event. People take it for
an indication that causes the event, and that is recorded in only half
of the reports of people who have it. For a real example, see [insulin
and ischaemic
stroke](https://pvverse.github.io/PVdagger/articles/biases.md).

**The DAG.**

``` r

dag <- pv_dag("Drug", "Event") |>
  add_confounder("Indication", drug = "+", event = "+") |>
  add_measurement("Indication")
plot(dag)
```

**What to expect.** A positive bias, which could look like a signal:

``` r

bias_paths(dag)
```

| path                                                 | bias     | note |
|:-----------------------------------------------------|:---------|:-----|
| Drug\* \<- Drug \<- Indication -\> Event -\> Event\* | positive |      |

**The reports.** Each line is an arrow of the DAG:

``` r

indication <- yes(0.1)
drug <- yes(ifelse(indication, 0.3, 0.001))
event <- yes(ifelse(indication, 0.03, 0.01)) # the drug is not here: it has no effect
recorded <- indication & yes(0.5)
```

**The analyses.** The right answer is 1:

``` r

rbind(
  "All reports" = ror(drug, event),
  "Restrict to the recorded indication" = ror(drug, event, recorded),
  "Exclude the recorded indication" = ror(drug, event, !recorded)
)
```

|                                     | cases |  ROR | CI           |
|:------------------------------------|------:|-----:|:-------------|
| All reports                         |   960 | 2.74 | 2.56 to 2.93 |
| Restrict to the recorded indication |   480 | 1.02 | 0.91 to 1.14 |
| Exclude the recorded indication     |   480 | 2.86 | 2.61 to 3.14 |

Restricting removes the bias, with fewer cases. Excluding leaves it as
it was. We can see why by looking at who really has the indication among
the reports that do not record it:

``` r

round(100 * c(
  drug = mean(indication[!recorded & drug]),
  "other drugs" = mean(indication[!recorded & !drug])
))
#>        drug other drugs 
#>          94           4
```

Almost everyone on the drug still has the indication, although nobody
wrote it down. This is what
[`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md)
warns about:

``` r

bias_paths(exclude(dag, "Indication*"))
```

| path | bias | note |
|:---|:---|:---|
| Drug\* \<- Drug \<- Indication -\> Event -\> Event\* | positive | may be amplified: the absence of Indication\* is ambiguous |

### How complete must the record be?

Here we calculate the results from the chances above, as if there were
infinitely many reports, so that nothing is due to chance. We also add
adjusting, here with Mantel-Haenszel, which pools the reports with and
without the record. The code is in the source of this page, linked at
the top.

![Reporting odds ratio by how often the indication is recorded.
Restricting is always 1. Adjusting falls steadily from 2.6 to 1.
Excluding stays as high as with no correction until the record is almost
complete, and then falls to
1.](simulations_files/figure-html/unnamed-chunk-11-1.png)

- **Restricting** works even if the record is rarely there, as long as
  it is true and recording it does not depend on the drug or the event.
- **Adjusting** removes only the part of the bias that is recorded.
- **Excluding** does almost nothing until the record is nearly complete.
  With 90% of the indications recorded, the odds ratio is still 2.5.

### What if the record can be wrong?

Now the indication is also recorded, by mistake, in 5% of the people who
do not have it:

|                      | No correction | Exclude | Adjust | Restrict |
|:---------------------|--------------:|--------:|-------:|---------:|
| Never by mistake     |          2.62 |    2.74 |   1.60 |     1.00 |
| Sometimes by mistake |          2.62 |    2.73 |   2.08 |     1.61 |

Restricting is still the best choice here, but it no longer removes the
bias. Among the reports that record the indication, those on the drug
have it, while many of the others do not. This is why
[`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md)
keeps listing the bias, with a condition:

``` r

bias_paths(restrict_to(dag, "Indication*"))
```

| path | bias | note |
|:---|:---|:---|
| Drug\* \<- Drug \<- Indication -\> Event -\> Event\* | positive | closed only if Indication\* is always true, and details such as severity or dose do not differ with the drug |

### What if the record is true, but lacks details?

Now the indication is always recorded, and never by mistake, but it can
be mild, moderate or severe. With a more severe one, both the drug and
the event are more common. We restrict to the indication, so everyone
here has it:

``` r

severity <- sample(c("mild", "moderate", "severe"), n, replace = TRUE, prob = c(0.5, 0.3, 0.2))
drug <- yes(c(mild = 0.05, moderate = 0.2, severe = 0.5)[severity])
event <- yes(c(mild = 0.01, moderate = 0.03, severe = 0.09)[severity]) # the drug is not here

rbind(
  "Restrict to the indication" = ror(drug, event),
  "Restrict to the severe indication" = ror(drug, event, severity == "severe")
)
```

|                                   | cases |  ROR | CI           |
|:----------------------------------|------:|-----:|:-------------|
| Restrict to the indication        | 11167 | 2.43 | 2.37 to 2.49 |
| Restrict to the severe indication |  9065 | 0.99 | 0.96 to 1.02 |

This is called channelling: the drug is given more to those with a more
severe disease. It is why the note above asks for more than a record
that is always true.

**To remember.** Ask not only whether a confounder is recorded, but also
how often it is missing and how often it is wrong, whether this depends
on the drug or the event, and which details are lost.

## Selecting on something that the drug and the event both affect

**The truth.** The drug has no effect on the event. A report is more
likely to be serious if it has the drug, for example because it is used
for a serious disease, or the event. Either is enough. For a real
example, see [pembrolizumab and cardiac
failure](https://pvverse.github.io/PVdagger/articles/biases.md).

**The DAG.** Seriousness is a collider. We analyse only the serious
reports:

``` r

dag <- pv_dag("Drug", "Event") |>
  add_collider("Serious", drug = "+", event = "+", selected_when = "either")
plot(dag)
```

**What to expect.** A negative bias, which could hide a signal:

``` r

bias_paths(dag)
```

| path                                              | bias     | note |
|:--------------------------------------------------|:---------|:-----|
| Drug\* \<- Drug -\> Serious \<- Event -\> Event\* | negative |      |

If we exclude the serious reports instead, the direction is unclear. We
will see why below:

``` r

bias_paths(exclude(dag, "Serious"))
```

| path                                              | bias    | note |
|:--------------------------------------------------|:--------|:-----|
| Drug\* \<- Drug -\> Serious \<- Event -\> Event\* | unclear |      |

**The reports.**

``` r

drug <- yes(0.05)
event <- yes(0.02) # does not depend on the drug
serious <- yes(ifelse(drug | event, 0.9, 0.3))
```

**The analyses.** The right answer is 1:

``` r

rbind(
  "All reports" = ror(drug, event),
  "Restrict to serious reports" = ror(drug, event, serious),
  "Exclude serious reports" = ror(drug, event, !serious)
)
```

|                             | cases |  ROR | CI           |
|:----------------------------|------:|-----:|:-------------|
| All reports                 |  1024 | 1.02 | 0.96 to 1.09 |
| Restrict to serious reports |   921 | 0.34 | 0.32 to 0.36 |
| Exclude serious reports     |   103 | 6.95 | 5.69 to 8.49 |

There was no bias until we created it. Among the serious reports, those
without the drug have the event more often than usual, as it is one of
the things that made them serious. This makes the event look less common
with the drug.

### Excluding is not the opposite of restricting

Above, excluding the serious reports gave a positive bias. This depends
on how likely a report is to be serious with both the drug and the
event, compared with only one of them. Here are the exact odds ratios
with other chances:

``` r

odds_ratio <- function(x) x[1] * x[4] / (x[2] * x[3]) # neither, drug, event, both

serious <- rbind(
  "Both are as good as one" = c(0.3, 0.9, 0.9, 0.9),
  "Each adds its own chance" = c(0.1, 0.4, 0.4, 0.6),
  "The chances add up" = c(0.1, 0.4, 0.4, 0.7)
)
data.frame(
  Neither = serious[, 1], Drug = serious[, 2], Event = serious[, 3], Both = serious[, 4],
  Restrict = round(apply(serious, 1, odds_ratio), 2),
  Exclude = round(apply(1 - serious, 1, odds_ratio), 2)
)
```

|                          | Neither | Drug | Event | Both | Restrict | Exclude |
|:-------------------------|--------:|-----:|------:|-----:|---------:|--------:|
| Both are as good as one  |     0.3 |  0.9 |   0.9 |  0.9 |     0.33 |    7.00 |
| Each adds its own chance |     0.1 |  0.4 |   0.4 |  0.6 |     0.37 |    1.00 |
| The chances add up       |     0.1 |  0.4 |   0.4 |  0.7 |     0.44 |    0.75 |

The drug has no effect, so the right answer is always 1. Restricting to
the serious reports gives a negative bias in all three cases. Excluding
them gives a positive bias in the first, none in the second, and a
negative one in the third. The DAG cannot tell which, because it does
not say how likely a report is to be serious with both the drug and the
event.

In the third case, the drug looks protective among the serious reports
and also among the others, although it has no effect. The same result in
both groups is not a confirmation: splitting the reports by seriousness
created both.

### When both are needed

The direction changes if the drug and the event must occur *together*.
This is the case when people report because they suspect that the drug
caused the event. Now `yes()` decides among people, not reports, and
only some of them are reported:

``` r

dag <- pv_dag("Drug", "Event") |>
  add_suspicion()
plot(dag)
```

``` r

bias_paths(dag)
```

| path                             | bias     | note |
|:---------------------------------|:---------|:-----|
| Drug\* -\> Suspicion \<- Event\* | positive |      |

``` r

drug <- yes(0.05)
event <- yes(0.02) # does not depend on the drug
reported <- yes(ifelse(drug & event, 0.1, 0.02))

rbind(
  "Everyone" = ror(drug, event),
  "Those reported" = ror(drug, event, reported)
)
```

|                | cases |  ROR | CI           |
|:---------------|------:|-----:|:-------------|
| Everyone       |  1054 | 1.05 | 0.98 to 1.12 |
| Those reported |   102 | 4.80 | 3.83 to 6.03 |

We only ever see the second line. No subgroup removes this bias, because
the selection happened before the reports reached us.

But why are the others reported? Often because someone suspected
*another* drug of *another* event. What matters is whether this pair is
suspected more than the others, which here are all reported with a
chance of 0.5:

``` r

reported_if <- function(suspected) yes(ifelse(drug & event, suspected, 0.5))

rbind(
  "Suspected less than the others" = ror(drug, event, reported_if(0.2)),
  "Suspected as much" = ror(drug, event, reported_if(0.5)),
  "Suspected more" = ror(drug, event, reported_if(0.9))
)
```

|                                | cases |  ROR | CI           |
|:-------------------------------|------:|-----:|:-------------|
| Suspected less than the others |   213 | 0.43 | 0.37 to 0.49 |
| Suspected as much              |   525 | 1.04 | 0.95 to 1.13 |
| Suspected more                 |   950 | 1.90 | 1.77 to 2.03 |

[`add_suspicion()`](https://pvverse.github.io/PVdagger/reference/add_suspicion.md)
describes the last line. A reaction that nobody expects can be in the
first one, and there the bias hides the signal.

### Reports without a suspicion

Some reports are made without any suspicion. In trials, active
surveillance and patient support programmes, events can be recorded
whether or not someone thinks of a reaction, and these reports can enter
the database in large numbers.

Suppose that many people in a programme take the drug. Outside it, the
event is rarely suspected to be a reaction, for example because the
disease can explain it, and is reported less than other events. In the
programme, everything is reported. The source of a report then affects
both the drug and the event that we find in it:

``` r

dag <- pv_dag("Drug", "Event") |>
  add_reporting_factor("Programme", drug = "+", event = "+") |>
  add_measurement("Programme", absence = "informative")
plot(dag)
```

``` r

bias_paths(dag)
```

| path                             | bias     | note |
|:---------------------------------|:---------|:-----|
| Drug\* \<- Programme -\> Event\* | positive |      |

The drug still has no effect. Here everyone had some event, and `event`
is the one that we study:

``` r

programme <- yes(0.05)
drug <- yes(ifelse(programme, 0.8, 0.05))
event <- yes(0.05) # does not depend on the drug, or on the programme
reported <- programme | yes(ifelse(event, 0.05, 0.2)) # outside, only if suspected

rbind(
  "All reports" = ror(drug, event, reported),
  "Only the programme" = ror(drug, event, reported & programme),
  "Without the programme" = ror(drug, event, reported & !programme)
)
```

|                       | cases |  ROR | CI           |
|:----------------------|------:|-----:|:-------------|
| All reports           |  2156 | 2.91 | 2.75 to 3.08 |
| Only the programme    |  2048 | 0.98 | 0.89 to 1.08 |
| Without the programme |   108 | 0.88 | 0.72 to 1.06 |

Neither source is biased on its own. The bias comes from mixing them:
the drug is mostly in the reports where this event is not filtered by
suspicion. If the event were suspected *more* than the others outside
the programme, the bias would be negative.

So it is important to condition on the source of the report, by
analysing each one separately or by adjusting for it. This works if the
source is recorded correctly. It does not remove a suspicion of this
drug with this event, which can still bias the reports outside the
programme.

### When there is no bias

Selecting on something that the drug and the event both affect does not
always cause bias. Suppose that the drug doubles the chance of being
selected, and the event triples it, *whether or not the other is there*.
With both, the chance is then 2 x 3 = 6 times higher.

Take 1,000 people with each combination. The drug has no effect, so the
event is as common with the drug as without it:

|  | Neither | Drug only | Event only | Both | Event with the drug | Event without the drug |
|:---|---:|---:|---:|---:|:---|:---|
| Everyone | 1000 | 1000 | 1000 | 1000 | 50% | 50% |
| Those selected | 50 | 100 | 150 | 300 | 75% | 75% |

Among those selected, the event is more common than it was, but
*equally* so with and without the drug. The comparison does not change,
and the odds ratio is still 1.

There is a bias when the chance with both is not what we get by
multiplying. In the examples above:

|  | Neither | Drug | Event | Both, if they multiplied | Both, in the example | Exact odds ratio |
|:---|---:|---:|---:|---:|---:|---:|
| Either is enough | 0.30 | 0.90 | 0.90 | 2.70 | 0.9 | 0.33 |
| Both are needed | 0.02 | 0.02 | 0.02 | 0.02 | 0.1 | 5.00 |
| Each multiplies the chance | 0.05 | 0.10 | 0.15 | 0.30 | 0.3 | 1.00 |

- **Lower than by multiplying:** too few of those selected have both,
  and the bias is negative. With “either”, one cause already makes
  selection likely, and the other adds little. Here multiplying would
  even give 2.7, which no chance can reach.
- **Higher than by multiplying:** too many have both, and the bias is
  positive.

This is about those who are selected. Among those left out there is a
bias even if the chances multiply: here the odds ratio is 0.87. And with
real reports we rarely know these chances, so we cannot count on them to
multiply.

**To remember.** Before restricting to some reports, ask whether the
drug and the event both affect which ones they are. If so, do not
restrict to them, and do not exclude them either. If the selection has
already happened, as with suspicion, keep the bias in mind when you
interpret the result.

## Reports prompted by media attention

**The truth.** The drug has no effect on the event. Halfway through the
period, the media suggest that it does. From then on, some reports are
made only because of this attention, and they mention both.

**The DAG.** The attention acts on the drug and the event together, not
on each separately. It can prompt reports that mention both, and it can
raise the suspicion, so that people who really have both are more likely
to be reported:

``` r

dag <- pv_dag("Drug", "Event") |>
  add_notoriety("Media attention")
plot(dag)
```

**What to expect.** A positive bias:

``` r

bias_paths(dag)
```

| path                                   | bias     | note |
|:---------------------------------------|:---------|:-----|
| Drug\* -\> Suspicion \<- Event\*       | positive |      |
| Drug\* \<- Prompted report -\> Event\* | positive |      |

It would be smaller if we could exclude the reports prompted by the
attention, but usually nothing in a report says so. What we have is the
date. With only the reports from before the attention, the note says
what is needed:

``` r

bias_paths(exclude(dag, "Media attention"))
```

| path | bias | note |
|:---|:---|:---|
| Drug\* -\> Suspicion \<- Event\* | positive | closed only if Media attention is the only reason for Suspicion |
| Drug\* \<- Prompted report -\> Event\* | positive | closed only if Media attention is the only reason for Prompted report |

**The reports.**

``` r

after <- yes(0.5)
prompted <- after & yes(0.002) # a few extra reports
drug <- yes(0.05) | prompted
event <- yes(0.01) | prompted # does not depend on the drug
```

**The analyses.** The right answer is 1:

``` r

rbind(
  "All reports" = ror(drug, event),
  "Before the attention" = ror(drug, event, !after),
  "After the attention" = ror(drug, event, after)
)
```

|                      | cases |  ROR | CI           |
|:---------------------|------:|-----:|:-------------|
| All reports          |  1502 | 2.97 | 2.81 to 3.14 |
| Before the attention |   233 | 0.93 | 0.82 to 1.06 |
| After the attention  |  1269 | 4.96 | 4.66 to 5.28 |

Two more reports in a thousand are enough to create a strong signal. The
earlier reports are free from this bias, but there are fewer cases among
them, and for a new drug there may be none. Looking at the two periods
separately is not enough, as the later one is still biased.

Here the attention prompted new reports. The result is similar if all
the reports are true, and the attention only makes people with both more
likely to be reported:

``` r

drug <- yes(0.05)
event <- yes(0.05) # does not depend on the drug
reported <- yes(ifelse(drug & event & after, 0.5, 0.1))

rbind(
  "All reports" = ror(drug, event, reported),
  "Before the attention" = ror(drug, event, reported & !after),
  "After the attention" = ror(drug, event, reported & after)
)
```

|                      | cases |  ROR | CI           |
|:---------------------|------:|-----:|:-------------|
| All reports          |   736 | 2.93 | 2.70 to 3.19 |
| Before the attention |   114 | 0.89 | 0.73 to 1.08 |
| After the attention  |   622 | 5.09 | 4.61 to 5.61 |

### Attention does not mean that the signal is false

Now the drug doubles the chance of the event. Everything else is as in
the first example, with the prompted reports:

``` r

drug <- yes(0.05)
event <- yes(ifelse(drug, 0.02, 0.01)) | prompted
drug <- drug | prompted

rbind(
  "All reports" = ror(drug, event),
  "Before the attention" = ror(drug, event, !after),
  "After the attention" = ror(drug, event, after)
)
```

|                      | cases |  ROR | CI           |
|:---------------------|------:|-----:|:-------------|
| All reports          |  2060 | 4.18 | 3.99 to 4.39 |
| Before the attention |   503 | 2.09 | 1.90 to 2.29 |
| After the attention  |  1557 | 6.19 | 5.84 to 6.56 |

After the attention, the odds ratio is high whether or not the drug has
an effect. Only the earlier reports tell the two situations apart.

### When the reports create the attention

So far the attention came from outside. Often the reports come first: an
excess is noticed, the attention follows, and it brings more reports.
The DAG cannot show this, as the arrows would go around in a circle.

Here are 100,000 drugs, none with an effect, each with 500 reports in
each period. If the first period shows a signal, with at least 3 cases
and a confidence interval above 1, the attention brings 10 more cases in
the second:

``` r

drugs <- 1e5
period <- function() {
  data.frame(cases = rbinom(drugs, 500, 0.01), reports = 500, other_cases = rbinom(drugs, 20000, 0.01))
}
rors <- function(x) {
  pvda::ror(a = x$cases, b = x$reports - x$cases, c = x$other_cases, d = 20000 - x$other_cases)
}

before <- period()
signal <- before$cases >= 3 & rors(before)$ror2.5 > 1
unprompted <- period()
after <- transform(unprompted, cases = cases + 10, reports = reports + 10)

data.frame("Median ROR" = round(c(
  "Before the attention" = median(rors(before)$ror[signal]),
  "After the attention" = median(rors(after)$ror[signal]),
  "After, without the prompted reports" = median(rors(unprompted)$ror[signal])
), 2), check.names = FALSE)
```

|                                     | Median ROR |
|:------------------------------------|-----------:|
| Before the attention                |       2.13 |
| After the attention                 |       2.96 |
| After, without the prompted reports |       0.97 |

These are the 3.2% of the drugs that got attention. The earlier reports
show a signal too, by chance, because that is how these drugs were
chosen. Only new reports that the attention did not prompt give the
right answer.

This is a simplification. Real attention can also increase the reports
of the drug with other events, or of the event with other drugs, and
these push the odds ratio down instead.

**To remember.** Look at the reports over time. If the signal was there
before the attention, the attention did not create it, but the signal
may have created the attention: look for other data to confirm it. If it
was not there, there may be a bias, or there were too few reports to see
it.

## Another drug that hides the signal

**The truth.** The drug doubles the chance of the event. Another drug,
the competitor, increases it twenty times and is in many reports.

**The DAG.**

``` r

dag <- pv_dag("Drug", "Event") |>
  add_drug_competition("Competitor")
plot(dag)
```

**What to expect.** A negative bias, called masking, which could hide
the signal:

``` r

bias_paths(dag)
```

| path | bias | note |
|:---|:---|:---|
| Drug\* -\> Any drug reported \<- Competitor\* \<- Competitor -\> Event -\> Event\* | negative |  |

If we exclude the competitor, `bias_paths(exclude(dag, "Competitor*"))`
lists no bias.

**The reports.** To keep it simple, each report has only one drug:

``` r

drugs <- c("drug", "competitor", "other")
reported <- sample(drugs, n, replace = TRUE, prob = c(0.02, 0.1, 0.88))
drug <- reported == "drug"
competitor <- reported == "competitor"
event <- yes(ifelse(competitor, 0.2, ifelse(drug, 0.02, 0.01)))
```

**The analyses.** The right answer is about 2:

``` r

rbind(
  "All reports" = ror(drug, event),
  "Exclude the competitor" = ror(drug, event, !competitor),
  "Exclude the competitor only with the event" = ror(drug, event, !(competitor & event))
)
```

|                                            | cases |  ROR | CI           |
|:-------------------------------------------|------:|-----:|:-------------|
| All reports                                |   389 | 0.66 | 0.60 to 0.73 |
| Exclude the competitor                     |   389 | 1.98 | 1.79 to 2.20 |
| Exclude the competitor only with the event |   389 | 2.17 | 1.95 to 2.40 |

With all the reports, the drug even looks protective. It did not change:
what changed is what we compare it with. Excluding the competitor shows
the signal. If we exclude it only when it is reported with the event,
its other reports stay, and make the event look slightly rarer than it
is with other drugs.

**To remember.** Before concluding that there is no signal, look at
which drugs are in the other reports of the event.

## Solving one bias, worsening another

**The truth.** The drug doubles the chance of the event again. It is
taken for an indication that triples it. The competitor is now another
drug for the *same* indication. The indication is always recorded, and
never by mistake.

**The DAG.** We restrict to the indication, to remove the confounding:

``` r

dag <- pv_dag("Drug", "Event") |>
  add_confounder("Indication", drug = "+", event = "+") |>
  add_measurement("Indication") |>
  add_drug_competition("Competitor") |>
  add_arrow("Indication", "Competitor", sign = "+")
plot(restrict_to(dag, "Indication*"))
```

**What to expect.** The masking is still there. The list does not say
that it becomes stronger:

``` r

bias_paths(restrict_to(dag, "Indication*"))
```

| path | bias | note |
|:---|:---|:---|
| Drug\* \<- Drug \<- Indication -\> Event -\> Event\* | positive | closed only if Indication\* is always true, and details such as severity or dose do not differ with the drug |
| Drug\* \<- Drug \<- Indication -\> Competitor -\> Event -\> Event\* | positive | closed only if Indication\* is always true, and details such as severity or dose do not differ with the drug |
| Drug\* -\> Any drug reported \<- Competitor\* \<- Competitor -\> Event -\> Event\* | negative |  |

**The reports.** With the indication, half of the reports are of the
competitor. Without it, almost none are:

``` r

indication <- yes(0.05)
reported <- ifelse(
  indication,
  sample(drugs, n, replace = TRUE, prob = c(0.1, 0.5, 0.4)),
  sample(drugs, n, replace = TRUE, prob = c(0.001, 0.001, 0.998))
)
drug <- reported == "drug"
competitor <- reported == "competitor"
increase <- ifelse(indication, 3, 1) * ifelse(drug, 2, 1) * ifelse(competitor, 5, 1)
event <- yes(0.01 * increase)
```

**The analyses.** The right answer is about 2:

``` r

rbind(
  "All reports" = ror(drug, event),
  "Restrict to the indication" = ror(drug, event, indication),
  "Exclude the competitor" = ror(drug, event, !competitor),
  "Both" = ror(drug, event, indication & !competitor)
)
```

|                            | cases |  ROR | CI           |
|:---------------------------|------:|-----:|:-------------|
| All reports                |   305 | 3.82 | 3.40 to 4.30 |
| Restrict to the indication |   287 | 0.59 | 0.52 to 0.66 |
| Exclude the competitor     |   305 | 5.10 | 4.54 to 5.73 |
| Both                       |   287 | 2.04 | 1.76 to 2.36 |

Confounding makes the signal too large. Restricting removes the
confounding, but now the drug is mostly compared with the competitor,
and the signal disappears. Only the two together give the right answer,
and only because we know the competitor and the indication is perfectly
recorded.

**To remember.** If a signal disappears after restricting, it may have
been confounding, or it may now be masked. Look at which drugs are left
in the comparison.

## When no bias is listed

### The signal is not false, but its size can be wrong

**The truth.** The drug triples the odds of the event. Half of the
people have a genetic variant that makes the event much more common, but
does not affect who takes the drug. It is not a confounder, and no bias
is listed:

``` r

dag <- pv_dag("Drug", "Event") |>
  add_variable("Variant") |>
  add_arrow("Variant", "Event", sign = "+")
nrow(bias_paths(dag))
#> [1] 0
```

**The reports.** We also look at what happens if the drug and the event
are sometimes missing, and sometimes recorded by mistake:

``` r

variant <- yes(0.5)
drug <- yes(0.1)
event <- yes(plogis(qlogis(ifelse(variant, 0.5, 0.05)) + log(3) * drug))
with_errors <- function(x) yes(ifelse(x, 0.8, 0.01))
```

**The analyses.** The right answer is 3:

``` r

rbind(
  "With the variant" = ror(drug, event, variant),
  "Without the variant" = ror(drug, event, !variant),
  "All reports" = ror(drug, event),
  "All reports, with errors" = ror(with_errors(drug), with_errors(event))
)
```

|                          | cases |  ROR | CI           |
|:-------------------------|------:|-----:|:-------------|
| With the variant         | 37369 | 2.95 | 2.89 to 3.01 |
| Without the variant      |  6744 | 2.99 | 2.91 to 3.08 |
| All reports              | 44113 | 2.08 | 2.05 to 2.11 |
| All reports, with errors | 30768 | 1.77 | 1.75 to 1.80 |

The odds ratio of everyone is not an average of those of the two groups.
The difference is small if the event is rare in both, but among reports
it may not be. So a result can change after restricting even if there
was no confounding to remove. Random errors make the signal smaller
still.

If the drug had no effect, all four would be 1. An empty list is about
false signals, not about size.

### Checking many DAGs

We chose the examples on this page. To be fairer, we also draw 1000 DAGs
at random, with other causes, competitors and selections, and random
chances that combine in different ways. The drug never has an effect.
For each, we compare the biases listed with the exact odds ratio. The
code is in the source of this page.

|                      | Exact: no bias | Exact: positive | Exact: negative |
|:---------------------|---------------:|----------------:|----------------:|
| No bias listed       |            118 |               0 |               0 |
| Only positive        |             10 |             219 |               0 |
| Only negative        |              2 |               0 |             104 |
| Different directions |              8 |             304 |             230 |
| Only unclear         |              2 |               1 |               2 |

When no bias was listed, there was none. When all those listed had the
same direction, the exact bias was never in the opposite one, although
sometimes there was no bias at all. When they had different directions,
either could prevail.

This is not a proof. Here everything is yes or no, and each cause always
pushes the same way. If it does not, the directions can be wrong. In
this example, both the drug and the event are on average more common
with age, but not in the middle group:

``` r

age <- sample(c("young", "middle", "old"), n, replace = TRUE, prob = c(0.3, 0.4, 0.3))
drug <- yes(c(young = 0.10, middle = 0.01, old = 0.12)[age])
event <- yes(c(young = 0.010, middle = 0.060, old = 0.014)[age]) # the drug is not here
ror(drug, event)
```

| cases |  ROR | CI           |
|------:|-----:|:-------------|
|  1047 | 0.45 | 0.43 to 0.48 |

Two “+” arrows would give a positive bias, but it is negative.

**To remember.** Give an arrow a sign only if the effect has the same
direction throughout. If it rises and falls, leave the sign out, and the
direction will be “unclear”.

## What to take from here

| Bias | What worked here | Why it may not work with real reports |
|----|----|----|
| Confounding by indication | Restrict to its record | The record can be wrong, or lack details such as severity |
| Collider | Do not condition on it | The selection may have already happened |
| Reports without a suspicion | Analyse each source separately | The source can be missing or wrong |
| Notoriety | Use the earlier reports | There may be too few, or they may have caused the attention |
| Masking | Exclude the competitor | There may be others that we do not know |
| Confounding and masking | Both together | All of the above |

In each case we knew the truth, the DAG was right, and only the biases
we added were there. With real reports none of this is certain, and
several biases act at once. If a result changes a lot between analyses,
this is a reason to look for an explanation, not to choose the one we
prefer.

For real cases, see [Thinking about bias in disproportionality
analysis](https://pvverse.github.io/PVdagger/articles/biases.md).
