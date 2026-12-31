# Draw a pharmacovigilance DAG

Arrows that cause bias are crimson if the bias is positive and blue if
it is negative (see
[`bias_paths()`](https://pvverse.github.io/pv_dagger/reference/bias_paths.md)).
Black arrows are causal, always in the DAG, not causing bias, or causing
bias in an unclear direction. An arrow on several biasing paths takes
the colour of the shortest one.

## Usage

``` r
# S3 method for class 'pv_dag'
plot(x, show = c("reporting", "measurement", "causal"), rankdir = "LR", ...)
```

## Arguments

- x:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- show:

  Character. How much to draw: "causal" for the constructs only,
  "measurement" to add how they are measured, or "reporting" (the
  default) for everything.

- rankdir:

  Character. The direction of the layout: "LR" for left to right or "TB"
  for top to bottom.

- ...:

  Not used.

## Value

[`plot()`](https://rdrr.io/r/graphics/plot.default.html) returns the
drawing, a `DiagrammeR` widget.

## Examples

``` r
plot(pv_dag("Drug A", "Bleeding"), show = "measurement")

{"x":{"diagram":"digraph DAG {\ngraph [layout = dot, newrank = true, rankdir = LR]\nnode [style = filled, fillcolor = white, penwidth = 3]\nsubgraph cluster_1 { style = bold; labeljust = l; color = lemonchiffon1; label = \"Causal Inquiry\";\n\"Drug A\" [shape = ellipse, color = brown]\n\"Bleeding\" [shape = ellipse, color = brown]\n\"Drug A*\" [shape = ellipse, color = orange]\n\"Bleeding*\" [shape = ellipse, color = orange] }\n\"Drug A\" -> \"Drug A*\" [label = \"+\", color = black, style = solid]\n\"Bleeding\" -> \"Bleeding*\" [label = \"+\", color = black, style = solid]\n\"Drug A\" -> \"Bleeding\" [label = \"?\", color = lightgrey, style = solid]\n{ rank = same; \"Drug A*\"; \"Bleeding*\" }\n}","config":{"engine":"dot","options":null}},"evals":[],"jsHooks":[]}
```
