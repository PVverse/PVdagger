# Thinking about bias in disproportionality analysis

A disproportionality analysis asks whether an event is reported with a
drug more than expected. “Expected” comes from the reports of all the
other drugs. If there are more reports than expected, the drug may cause
the event, but there are other explanations.

This page is about finding them. Each case has the same steps: what we
see, what else could explain it, the DAG, and what can be done. They
follow the life of a report, with one question for each stage:

1.  **Who takes the drug?**
2.  **How does it become a report?**
3.  **What is it compared with?**
4.  **What did our analysis do?**

The numbers are reports observed and expected in VigiBase, the WHO
global database, from [Charting and Sidestepping the Pitfalls of
Disproportionality
Analysis](https://doi.org/10.1007/s40264-025-01604-y), unless stated
otherwise. The DAGs are simplified. For how to use the package, see
[Using
PVdagger](https://pvverse.github.io/PVdagger/articles/PVdagger.md).

``` r

library(PVdagger)
```

## 1. Who takes the drug?

People who take a drug differ from those who do not. If the difference
also affects the event, it is a **confounder**.

### The reason for the drug: insulin and ischaemic stroke

**What we see.** More ischaemic strokes than expected with insulin.

**What else could explain it?** Insulin is taken for diabetes, and
diabetes increases the risk of stroke.

``` r

insulin <- pv_dag("Insulin", "Ischaemic stroke") |>
  add_confounder("Diabetes", drug = "+", event = "+") |>
  add_measurement("Diabetes")
plot(insulin)
```

**What can be done.** Compare people with diabetes with each other, by
keeping only the reports that record it:

| Reports           | Observed | Expected |
|-------------------|----------|----------|
| All               | 167      | 114      |
| Diabetes recorded | 81       | 166      |

The excess disappears. What about the reports *without* a diabetes
indication? There, insulin was still reported with stroke somewhat more
than expected, although with more uncertainty. This is not evidence
against confounding. People on insulin have diabetes even if nobody
wrote it down, while most people on other drugs do not.

This is why the package treats a missing record as “ambiguous”, and
warns against using it:

``` r

bias_paths(exclude(insulin, "Diabetes*"))
```

| path | bias | note |
|:---|:---|:---|
| Insulin\* \<- Insulin \<- Diabetes -\> Ischaemic stroke -\> Ischaemic stroke\* | positive | may be amplified: the absence of Diabetes\* is ambiguous |

Adjusting for the recorded indication has the same problem, because it
pools the reports with and without it.

### Another drug: hydrochlorothiazide and cough

**What we see.** More cough than expected with hydrochlorothiazide.

**What else could explain it?** People with hypertension often take it
together with an ACE inhibitor, which causes cough.

``` r

hctz <- pv_dag("Hydrochlorothiazide", "Cough") |>
  add_variable(c("Hypertension", "ACE inhibitors")) |>
  add_arrow("Hypertension", c("Hydrochlorothiazide", "ACE inhibitors"), sign = "+") |>
  add_arrow("ACE inhibitors", "Cough", sign = "+") |>
  add_measurement("ACE inhibitors")
plot(hctz)
```

**What can be done.** Any variable along the path can be used, not only
the first one. Here, the reports with ACE inhibitors were excluded:

| Reports                   | Observed | Expected |
|---------------------------|----------|----------|
| All                       | 512      | 455      |
| No ACE inhibitor recorded | 322      | 331      |

Excluding worked here, although it did not for diabetes. A likely reason
is that drugs are recorded more often than indications. How well it
works depends on how complete the record is, so the package is cautious:

``` r

bias_paths(exclude(hctz, "ACE inhibitors*"))
```

| path | bias | note |
|:---|:---|:---|
| Hydrochlorothiazide\* \<- Hydrochlorothiazide \<- Hypertension -\> ACE inhibitors -\> Cough -\> Cough\* | positive | may be amplified: the absence of ACE inhibitors\* is ambiguous |

### A bias that hides a signal: finasteride and breast cancer

**What we see.** Nothing remarkable: about as many reports as expected.

**What else could explain it?** Finasteride is mostly taken by men, who
rarely have breast cancer. The comparison includes many women. The two
arrows have opposite signs, so the bias is negative, in blue:

``` r

finasteride <- pv_dag("Finasteride", "Breast cancer") |>
  add_confounder("Male sex", drug = "+", event = "-") |>
  add_measurement("Male sex", absence = "informative")
plot(finasteride)
```

**What can be done.** Sex is usually recorded, so the analysis can be
stratified:

| Reports | Observed | Expected |
|---------|----------|----------|
| All     | 59       | 47       |
| Men     | 47       | 1        |
| Women   | 7        | 2        |

Breast cancer in men is in the product information of finasteride,
although registry studies disagree, and other confounders may remain.

**No disproportionality does not mean no problem.** Look for what could
hide a signal, not only for what could create one.

## 2. How does it become a report?

An event must be noticed, recorded and reported. Each step can depend on
the drug.

### Attention: MMR vaccine and autism

**What we see.** Until 1998 there was a single report. In 1999 there
were 42, with 0.4 expected.

**What else could explain it?** In 1998, a fraudulent paper, now
retracted, claimed a link. The attention changed what was reported, not
what happened. It acts on the vaccine and autism together, in two ways.
Children who had both were more likely to be reported, because someone
now suspected a link. And some reports were prompted by the attention
itself, and mention both:

``` r

mmr <- pv_dag("MMR vaccine", "Autism") |>
  add_notoriety("Media attention")
plot(mmr)
```

**What can be done.** Look at the reports over time, and use those from
before the attention. This only works if the date is known. Analysing
the two periods separately is not enough: the later reports are still
biased.

The [PVdagger paper](https://doi.org/10.1007/s40264-025-01628-4) draws
this bias differently, but what can be done is the same. There, the
attention makes the two records more common separately, and that DAG
alone would suggest that the later reports can be used too, if analysed
separately. The DAG here agrees better with the advice to use only the
earlier ones.

### Closer monitoring: clozapine and hyperkalaemia

**What we see.** More hyperkalaemia than expected with clozapine, though
not significantly (in FAERS, from the [PVdagger
paper](https://doi.org/10.1007/s40264-025-01628-4)).

**What else could explain it?** People on clozapine have frequent blood
tests, because of the risk of agranulocytosis. The tests also find
hyperkalaemia, which goes unnoticed in others.

``` r

clozapine <- pv_dag("Clozapine", "Hyperkalaemia") |>
  add_ascertainment("drug", name = "Blood tests")
plot(clozapine)
```

**What can be done.** Compare people who were all tested, by keeping the
reports that record laboratory tests. This reduced the
disproportionality.

### Reports without a suspicion: trials and programmes

Most reports are made because someone suspects a reaction. Others are
not: in trials, active surveillance and patient support programmes,
events can be recorded whether or not anyone suspects the drug, and
these reports can enter the database in large numbers.

**What else could explain a signal?** Suppose that a drug is mostly
reported from a programme. Events that are rarely suspected to be a
reaction, such as those that the disease can explain, are more common
there than among the other reports. The source of the report affects
both the drug and the event that are recorded:

``` r

programme <- pv_dag("Drug", "Event") |>
  add_reporting_factor("Programme", drug = "+", event = "+") |>
  add_measurement("Programme", absence = "informative")
plot(programme)
```

If the event is suspected more than others outside the programme, its
arrow is negative, and the bias can hide a signal.

**What can be done.** Condition on the source of the report: analyse
each source separately, or adjust for it. This only works if the source
is recorded correctly. See an example with [simulated
reports](https://pvverse.github.io/PVdagger/articles/simulations.html#reports-without-a-suspicion).

### The reason recorded as the event: lanadelumab and hereditary angioedema

**What we see.** 1707 reports, with 0.6 expected.

**What else could explain it?** Lanadelumab is only used for hereditary
angioedema. The arrow goes the other way: the “event” is the reason for
the drug.

``` r

lanadelumab <- pv_dag("Lanadelumab", "Hereditary angioedema", scenario = "non-causal") |>
  add_arrow("Hereditary angioedema", "Lanadelumab", sign = "+")
plot(lanadelumab)
```

**What can be done.** No subgroup solves this. It takes clinical
knowledge, and reading the reports: a drug can also make the disease it
treats worse.

Here the event is the indication itself. Sometimes the indication is a
different condition, but is recorded as the event: a report for a
migraine drug may list “headache”, when it is the migraine being
treated. In that case, add the indication with
`add_misrecorded_indication("Migraine")`.

## 3. What is it compared with?

The expected number depends on all the other reports. They can change it
without having anything to do with the drug.

### Masking: venlafaxine and rhabdomyolysis

**What we see.** In 2003, fewer reports of rhabdomyolysis than expected
with venlafaxine.

**What else could explain it?** Statins cause rhabdomyolysis, and are in
a large share of its reports. They raise what is expected for every
other drug.

``` r

venlafaxine <- pv_dag("Venlafaxine", "Rhabdomyolysis") |>
  add_drug_competition("Statins")
plot(venlafaxine)
```

**What can be done.** Exclude them. In the study, these were the reports
of statins *with* rhabdomyolysis:

| Reports up to 2003                 | Observed | Expected |
|------------------------------------|----------|----------|
| All                                | 15       | 23       |
| Without statins and rhabdomyolysis | 14       | 6        |

The signal could have been seen in 2003, years before it emerged from
all the reports, in 2010. Excluding works here because the bias comes
from the records themselves: what matters is that statins are
*reported*, not that they were taken.

### Dilution: a wave of other reports

The opposite can also happen. Many reports of *another* drug with
*another* event, such as COVID-19 vaccines with reactions at the
injection site, make the event of interest look rare among the other
reports. This can inflate a signal:

``` r

dilution <- pv_dag("Drug", "Event") |>
  add_background_dilution("COVID-19 vaccines", "Site reactions")
plot(dilution)
```

**What can be done.** Exclude the wave of reports.

## 4. What did our analysis do?

Subgroups can remove a bias, but also create one.

### Conditioning on a collider: pembrolizumab and cardiac failure

**What we see.** More cardiac failure than expected with pembrolizumab,
which is known to be toxic to the heart. If only serious reports are
kept, the excess disappears:

| Reports | Observed | Expected |
|---------|----------|----------|
| All     | 359      | 152      |
| Serious | 261      | 291      |

**What else could explain it?** Cardiac failure makes a report serious.
So does pembrolizumab, or the cancer it is used for. Seriousness is a
**collider**: a common effect. Among serious reports, those without
pembrolizumab need another reason to be serious, and cardiac failure is
one.

``` r

pembrolizumab <- pv_dag("Pembrolizumab", "Cardiac failure") |>
  add_collider("Serious", drug = "+", event = "+")
plot(pembrolizumab)
```

**What can be done.** Do not restrict to serious reports. Without
conditioning, the collider causes no bias.

The direction depends on the signs. CAR-T therapy improves survival,
while infections can be fatal. Restricting to fatal reports therefore
has the opposite effect, and inflates the signal:

``` r

pv_dag("CAR-T", "Infection") |>
  add_collider("Death", drug = "-", event = "+") |>
  bias_paths()
```

| path                                                      | bias     | note |
|:----------------------------------------------------------|:---------|:-----|
| CAR-T\* \<- CAR-T -\> Death \<- Infection -\> Infection\* | positive |      |

### Solving one bias, worsening another: tisagenlecleucel and anaemia

**What we see.** More anaemia than expected with tisagenlecleucel.
Leukaemia can cause anaemia, so we restrict to it, and the excess
disappears:

| Reports                | Observed | Expected |
|------------------------|----------|----------|
| All                    | 70       | 23       |
| Leukaemia recorded     | 33       | 36       |
| Leukaemia not recorded | 37       | 14       |

Was it all confounding?

**What else could explain it?** After restricting, tisagenlecleucel is
compared with other drugs for leukaemia, such as ibrutinib, imatinib and
venetoclax. They are associated with anaemia too, and are much more
common among the reports with leukaemia, so they mask more.

``` r

tisagenlecleucel <- pv_dag("Tisagenlecleucel", "Anaemia") |>
  add_confounder("Leukaemia", drug = "+", event = "+") |>
  add_measurement("Leukaemia") |>
  add_drug_competition("Other leukaemia drugs") |>
  add_arrow("Leukaemia", "Other leukaemia drugs", sign = "+") |>
  restrict_to("Leukaemia*")
plot(tisagenlecleucel)
```

``` r

bias_paths(tisagenlecleucel)
```

| path | bias | note |
|:---|:---|:---|
| Tisagenlecleucel\* \<- Tisagenlecleucel \<- Leukaemia -\> Anaemia -\> Anaemia\* | positive | closed only if Leukaemia\* is always true, and details such as severity or dose do not differ with the drug |
| Tisagenlecleucel\* \<- Tisagenlecleucel \<- Leukaemia -\> Other leukaemia drugs -\> Anaemia -\> Anaemia\* | positive | closed only if Leukaemia\* is always true, and details such as severity or dose do not differ with the drug |
| Tisagenlecleucel\* -\> Any drug reported \<- Other leukaemia drugs\* \<- Other leukaemia drugs -\> Anaemia -\> Anaemia\* | negative |  |

The DAG shows that masking is still there and that it is negative. It
does not show that it has become stronger: for that, look at which drugs
and events are common after restricting.

**What can be done.** There is no clean answer. The reports without
leukaemia avoid this masking, but are probably still confounded. Show
both results, and say what could bias each of them.

## Which method for which bias

| Bias | Most likely to help | Be careful |
|----|----|----|
| Confounding by indication | Restrict to its record | A missing indication says little; restricting can amplify masking |
| Confounding by another drug | Restrict to its record, or exclude it if drugs are recorded well | Both depend on how complete the record is |
| Confounding by sex or age | Stratify or adjust | Keep the missing values apart |
| Notoriety | Use the reports from before | There may be few |
| Closer monitoring | Restrict to those monitored | Monitoring may not be recorded |
| Reports without a suspicion | Stratify by or adjust for the source of the report | The source can be missing or wrong |
| Reason recorded as event | Read the reports | No subgroup solves it |
| Masking and dilution | Exclude the competing reports | There may be other competitors |
| Colliders | Do not condition on them | Seriousness and death are common ones |

None of these is certain to remove a bias. Reports are incomplete,
records can be wrong, and a smaller group gives a less certain result.

## What a DAG does not show

- **How large a bias is**, or which one prevails. [Simulated
  reports](https://pvverse.github.io/PVdagger/articles/simulations.md)
  show how much this can vary.
- **An effect limited to some people.** Hepatitis with ceftriaxone is
  reported about as often as expected overall, but more than expected
  from the age of 75. Look at subgroups for this too, not only to remove
  bias.
- **How the event was defined.** Too few terms can miss reports, and too
  many can hide a specific reaction.
- **Reports that are not independent.** Anhedonia with docetaxel had 886
  reports and 101 expected, mostly from what was probably a single
  litigation.
- **What a single report is worth.** Photosensitivity with montelukast
  was a signal without any disproportionality, thanks to a few
  convincing cases.
- **What you did not think of.** An empty list of biases means that none
  follows from *this* DAG.

Disproportionality is one clue. It can support a signal, but neither its
presence nor its absence is a proof.

## Try it on your own question

1.  Who takes this drug, and could that explain the event?
2.  Why might this event be noticed, recorded or reported more with this
    drug?
3.  What are the other reports about?
4.  Does my analysis condition on something that the drug and the event
    both affect?
5.  For each bias: would it create this signal, or hide it?

If a bias is negative and there is a signal anyway, that bias alone
cannot explain it. If it is positive, it might.

## References

- Fusaroli M, Sartori D, van Puijenbroek EP, Norén GN. Charting and
  Sidestepping the Pitfalls of Disproportionality Analysis. *Drug
  Safety*.
  [doi:10.1007/s40264-025-01604-y](https://doi.org/10.1007/s40264-025-01604-y)
- Fusaroli M, Mitchell J, Rudolph A, Rocca E, Fusaroli R. Causal
  Inference Tools for Pharmacovigilance: Using Causal Graphs to Identify
  and Address Biases in Disproportionality Analysis. *Drug Safety*.
  [doi:10.1007/s40264-025-01628-4](https://doi.org/10.1007/s40264-025-01628-4)
