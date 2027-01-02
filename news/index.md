# Changelog

## PVdagger 2.0.0

PVdagger now works from your assumptions. You build a DAG one assumption
at a time, and the package lists the biases that follow from it, their
direction, and what different analyses could do about them.

### Changes that can affect existing code

- [`library(PVdagger)`](https://pvverse.github.io/PVdagger/) no longer
  loads DiagrammeR. Scripts that use its functions directly need
  [`library(DiagrammeR)`](https://rich-iannone.github.io/DiagrammeR/).

- In
  [`create_dag()`](https://pvverse.github.io/PVdagger/reference/create_dag.md),
  names with spaces or quotes now work as they are. Remove any quotes
  that you had added inside a name: write `"Bipolar disorder"`, not
  `"'Bipolar disorder'"`.

- [`create_dag()`](https://pvverse.github.io/PVdagger/reference/create_dag.md)
  now gives an error when the number of signs in a path is wrong, or
  when `scenario` is unknown.

- [`create_dag()`](https://pvverse.github.io/PVdagger/reference/create_dag.md)
  can draw a different graph from the same code, as some drawings were
  wrong. The sign of the drug’s arrow in chains of colliders and the
  `Rd` label in event competition bias are corrected. Notoriety is now
  just before the measurements, without arrows to `Rd` and `Re`.

### New features

- [`pv_dag()`](https://pvverse.github.io/PVdagger/reference/pv_dag.md)
  starts a DAG from a drug and an event, with how they are recorded and
  reported. [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
  draws it, with an optional legend.

- [`bias_paths()`](https://pvverse.github.io/PVdagger/reference/bias_paths.md)
  lists the biases in a DAG and their direction, and notes when an
  analysis may not fully remove them.

- Add causal structures with
  [`add_confounder()`](https://pvverse.github.io/PVdagger/reference/add_confounder.md),
  [`add_mediator()`](https://pvverse.github.io/PVdagger/reference/add_confounder.md),
  [`add_collider()`](https://pvverse.github.io/PVdagger/reference/add_collider.md),
  [`add_surrogate()`](https://pvverse.github.io/PVdagger/reference/add_surrogate.md)
  and
  [`add_composite()`](https://pvverse.github.io/PVdagger/reference/add_composite.md).

- Add how reports are made and recorded with
  [`add_measurement()`](https://pvverse.github.io/PVdagger/reference/add_measurement.md),
  [`add_reporting_factor()`](https://pvverse.github.io/PVdagger/reference/add_reporting_factor.md),
  [`add_notoriety()`](https://pvverse.github.io/PVdagger/reference/add_reporting_factor.md),
  [`add_ascertainment()`](https://pvverse.github.io/PVdagger/reference/add_ascertainment.md),
  [`add_suspicion()`](https://pvverse.github.io/PVdagger/reference/add_suspicion.md)
  and
  [`add_misrecorded_indication()`](https://pvverse.github.io/PVdagger/reference/add_misrecorded_indication.md).
  In
  [`add_notoriety()`](https://pvverse.github.io/PVdagger/reference/add_reporting_factor.md),
  attention acts on the drug and the event together, through suspicion
  and prompted reports. The paper and
  [`create_dag()`](https://pvverse.github.io/PVdagger/reference/create_dag.md)
  draw it as a common cause of the two records. The advice is the same,
  to use the reports from before the attention, but the new DAG agrees
  with it better.

- Add biases from the other reports in the database with
  [`add_drug_competition()`](https://pvverse.github.io/PVdagger/reference/add_drug_competition.md),
  [`add_event_competition()`](https://pvverse.github.io/PVdagger/reference/add_drug_competition.md)
  and
  [`add_background_dilution()`](https://pvverse.github.io/PVdagger/reference/add_drug_competition.md).

- Draw any other structure with
  [`add_variable()`](https://pvverse.github.io/PVdagger/reference/add_variable.md)
  and
  [`add_arrow()`](https://pvverse.github.io/PVdagger/reference/add_variable.md).
  Arrows can be left without a sign.

- Show an analysis with
  [`restrict_to()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md),
  [`exclude()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md),
  [`stratify_by()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md)
  and
  [`adjust_for()`](https://pvverse.github.io/PVdagger/reference/restrict_to.md),
  which use what is recorded, or with
  [`condition_on()`](https://pvverse.github.io/PVdagger/reference/condition_on.md).

- Three new guides: “Using PVdagger”, “Thinking about bias in
  disproportionality analysis”, with real cases, and “Seeing the biases
  in simulated reports”. The last two are on the website.

### Other changes

- The repository and the website are now called PVdagger, and there is a
  new logo.

## PVdagger 1.0.0

- First version, with
  [`create_dag()`](https://pvverse.github.io/PVdagger/reference/create_dag.md).
