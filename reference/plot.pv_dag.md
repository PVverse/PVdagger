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
plot(
  x,
  show = c("reporting", "measurement", "causal"),
  rankdir = "LR",
  legend = FALSE,
  ...
)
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

- legend:

  Logical. Whether to add a legend of the colours and shapes drawn.

- ...:

  Not used.

## Value

[`plot()`](https://rdrr.io/r/graphics/plot.default.html) returns the
drawing, a `DiagrammeR` widget.

## Details

Arrows with no sign are marked "+/-". The "+" of the arrows to `Rd` and
`Re` is not drawn, as reporting a drug always means that a drug is
reported.

Variables that are conditioned on are rectangles. They are gold and say
"only with" after
[`restrict_to()`](https://pvverse.github.io/pv_dagger/reference/restrict_to.md),
grey and "only without" after
[`exclude()`](https://pvverse.github.io/pv_dagger/reference/restrict_to.md),
half gold and "by stratum" after
[`stratify_by()`](https://pvverse.github.io/pv_dagger/reference/restrict_to.md),
and pale gold and "adjusted" after
[`adjust_for()`](https://pvverse.github.io/pv_dagger/reference/restrict_to.md).

## Examples

``` r
plot(pv_dag("Drug A", "Bleeding"), show = "measurement")

{"x":{"diagram":"digraph DAG {\ngraph [layout = dot, newrank = true, rankdir = LR]\nnode [style = filled, fillcolor = white, penwidth = 3]\nedge [labeldistance = 2.2]\nsubgraph cluster_1 { style = bold; labeljust = r; color = lemonchiffon1; label = \"Causal Inquiry\";\n\"Drug A\" [shape = ellipse, color = brown]\n\"Bleeding\" [shape = ellipse, color = brown]\n\"Drug A*\" [shape = ellipse, color = orange]\n\"Bleeding*\" [shape = ellipse, color = orange] }\n\"Drug A\" -> \"Drug A*\" [headlabel = \"+\", color = black, style = solid]\n\"Bleeding\" -> \"Bleeding*\" [headlabel = \"+\", color = black, style = solid]\n\"Drug A\" -> \"Bleeding\" [headlabel = \"?\", color = lightgrey, style = solid]\n{ rank = same; \"Drug A*\"; \"Bleeding*\" }\n}","config":{"engine":"dot","options":null}},"evals":[],"jsHooks":[]}plot(pv_dag("Drug A", "Bleeding"), legend = TRUE)

{"x":{"diagram":"digraph DAG {\ngraph [layout = dot, newrank = true, rankdir = LR]\nnode [style = filled, fillcolor = white, penwidth = 3]\nedge [labeldistance = 2.2]\nsubgraph cluster_1 { style = bold; labeljust = r; color = lemonchiffon1; label = \"Causal Inquiry\";\n\"Drug A\" [shape = ellipse, color = brown]\n\"Bleeding\" [shape = ellipse, color = brown]\n\"Drug A*\" [shape = ellipse, color = orange]\n\"Bleeding*\" [shape = ellipse, color = orange] }\n\"Rd\" [shape = box, color = pink, label = \"Any drug\\nreported\"]\n\"Re\" [shape = box, color = pink, label = \"Any event\\nreported\"]\n\"Drug A\" -> \"Drug A*\" [headlabel = \"+\", color = black, style = solid]\n\"Bleeding\" -> \"Bleeding*\" [headlabel = \"+\", color = black, style = solid]\n\"Drug A*\" -> \"Rd\" [headlabel = \"\", color = black, style = dashed]\n\"Bleeding*\" -> \"Re\" [headlabel = \"\", color = black, style = dashed]\n\"Drug A\" -> \"Bleeding\" [headlabel = \"?\", color = lightgrey, style = solid]\n{ rank = same; \"Drug A*\"; \"Bleeding*\" }\n{ rank = same; \"Rd\"; \"Re\" }\n\"legend of the DAG\" [shape = plaintext, style = solid, label = <<TABLE BORDER=\"1\" COLOR=\"lightgrey\" CELLBORDER=\"0\" CELLSPACING=\"0\"><TR><TD COLSPAN=\"2\" ALIGN=\"LEFT\"><B>Legend<\/B><\/TD><\/TR><TR><TD><FONT COLOR=\"brown\"><B>&#9679;<\/B><\/FONT><\/TD><TD ALIGN=\"LEFT\">Real world<\/TD><\/TR><TR><TD><FONT COLOR=\"orange\"><B>&#9679;<\/B><\/FONT><\/TD><TD ALIGN=\"LEFT\">Record<\/TD><\/TR><TR><TD><FONT COLOR=\"pink\"><B>&#9679;<\/B><\/FONT><\/TD><TD ALIGN=\"LEFT\">Reporting process<\/TD><\/TR><TR><TD><FONT COLOR=\"black\"><B>&#9633;<\/B><\/FONT><\/TD><TD ALIGN=\"LEFT\">Conditioned on<\/TD><\/TR><TR><TD><FONT COLOR=\"black\"><B>&#8594;<\/B><\/FONT><\/TD><TD ALIGN=\"LEFT\">No bias, or unclear direction<\/TD><\/TR><TR><TD><FONT COLOR=\"black\"><B>?<\/B><\/FONT><\/TD><TD ALIGN=\"LEFT\">Effect in question<\/TD><\/TR><\/TABLE>>]\n}","config":{"engine":"dot","options":null}},"evals":[],"jsHooks":[]}
```
