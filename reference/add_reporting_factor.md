# Add factors that affect reporting

A reporting factor makes the drug and the event more, or less, likely to
be recorded, whether or not they occurred. Examples are the calendar
year, the country and the type of reporter. Notoriety, such as media
attention to a possible reaction, increases both.

## Usage

``` r
add_reporting_factor(dag, name, drug = "", event = "")

add_notoriety(dag, name = "Notoriety")
```

## Arguments

- dag:

  A DAG created with
  [`pv_dag()`](https://pvverse.github.io/pv_dagger/reference/pv_dag.md).

- name:

  Character. The names of one or more new variables.

- drug, event:

  Character. The signs of the arrows from the factor to the measured
  drug and to the measured event: "+", "-", "?" or "".

## Value

The DAG with the new variables and their arrows.

## Examples

``` r
pv_dag("Drug A", "Bleeding") |>
  add_reporting_factor("Year", drug = "+", event = "-") |>
  add_notoriety("Media attention")
```
