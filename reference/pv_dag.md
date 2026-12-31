# Start a pharmacovigilance DAG

Creates a DAG for a potential adverse drug reaction. The drug and the
event define the causal inquiry, and both are always measured (`*`) and
reported (`Rd` and `Re`). Use
[`add_variable()`](https://pvverse.github.io/pv_dagger/reference/add_variable.md)
and
[`add_arrow()`](https://pvverse.github.io/pv_dagger/reference/add_variable.md)
to extend it, and
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) to draw it.

## Usage

``` r
pv_dag(drug, event, scenario = c("inquiry", "causal", "non-causal"))
```

## Arguments

- drug, event:

  Character. The names of the drug and of the event.

- scenario:

  Character. What to show between drug and event: "inquiry" (a question
  mark), "causal" (an arrow) or "non-causal" (no arrow).

## Value

A `pv_dag` object: a list with a table of `nodes` and a table of
`edges`.

## Details

`Rd` and `Re` stand for a report having at least one drug and at least
one event. They are drawn as squares because the data only contain such
reports.

## Examples

``` r
pv_dag("Drug A", "Bleeding")

dag <- pv_dag("Drug A", "Bleeding") |>
  add_variable("Age") |>
  add_arrow("Age", c("Drug A", "Bleeding"), sign = "+")
plot(dag, show = "causal")

{"x":{"diagram":"digraph DAG {\ngraph [layout = dot, newrank = true, rankdir = LR]\nnode [style = filled, fillcolor = white, penwidth = 3]\nsubgraph cluster_1 { style = bold; labeljust = l; color = lemonchiffon1; label = \"Causal Inquiry\";\n\"Drug A\" [shape = ellipse, color = brown]\n\"Bleeding\" [shape = ellipse, color = brown] }\n\"Age\" [shape = ellipse, color = brown]\n\"Drug A\" -> \"Bleeding\" [label = \"?\", color = lightgrey, style = solid]\n\"Age\" -> \"Drug A\" [label = \"+\", color = crimson, style = solid]\n\"Age\" -> \"Bleeding\" [label = \"+\", color = crimson, style = solid]\n}","config":{"engine":"dot","options":null}},"evals":[],"jsHooks":[]}
```
