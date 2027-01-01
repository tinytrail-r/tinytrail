# Getting started with tinytrail

``` r

library(tinytrail)
```

`tinytrail` is a package that — once initialized — leaves a ‘tiny trail’
of human- and AI-readable log-entries in a `yaml` that makes it
effortless to keep track of small to medium-sized projects. The package
is lightweight (hence ‘tiny’), has no dependencies and maintains a YAML
trail file recording which scripts produced which output files.

## One line per script

Call
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
once near the top of each script, with a short description of what the
script does. Then save your files as you normally would:

``` r

library(tinytrail)

# --- top of 01_clean.R ---
tinytrail(
  description = "Clean and reshape survey data",
  data_source = "Current Population Survey (BLS)"
)

survey <- read.csv("data/raw/survey.csv")

write.csv(survey, "data/clean/survey_clean.csv")   # recorded automatically
```

Files saved with common functions such as
[`write.csv()`](https://rdrr.io/r/utils/write.table.html),
[`saveRDS()`](https://rdrr.io/r/base/readRDS.html), `ggsave()`,
`write_csv()`, `write_xlsx()`,
[`png()`](https://rdrr.io/r/grDevices/png.html) and
[`pdf()`](https://rdrr.io/r/grDevices/pdf.html) are recorded
automatically. See
[`?recorded_functions`](https://tinytrail-r.github.io/tinytrail/reference/recorded_functions.md)
for the full list.

Optionally, put
[`tinytrail_the_end()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_the_end.md)
at the end of the script. It records the time between
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
and this marker as `script_runtime`, which is handy for scripts that
take a long time to run. If you run the code line by line, the time may
not be reliable.

``` r

# --- end of 01_clean.R ---
tinytrail_the_end()
```

That is all you need to add. The trail file (`_tinytrail.yaml`) is
created in the project root on the first run and updated on every
subsequent run:

``` yaml
# Project trail written by the R package tinytrail 0.3.0.
# Learn more: https://tinytrail-r.github.io/tinytrail/
scripts:
  01_clean.R:
    description: Clean and reshape survey data
    data_source: Current Population Survey (BLS)
    first_run: 2026-01-15 09:12
    latest_run: 2026-01-20 11:05
    script_runtime: 0.3 min
    n_outputs: 1
    outputs: data/clean/survey_clean.csv
  02_model.R:
    description: Fit logistic regression
    data_source: Cleaned survey data (01_clean.R)
    first_run: 2026-01-16 14:22
    latest_run: 2026-01-20 11:08
    script_runtime: 1.4 min
    n_outputs: 2
    outputs:
    - results/model_fit.rds
    - results/table_coefficients.csv
```

Scripts are listed by their path within the project, so a script in a
subfolder appears as, for example, `survey/01_clean.R`.

## If a file isn’t recorded automatically

Use
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
when the default doesn’t pick up a file, for example because you save
with a function that is not in the list. Wrap it around the file path.
It records the path and returns it unchanged:

``` r

cat(notes, file = tinytrail_write("results/notes.txt"))
```

If you use the same function often, add it once with `extra_hooks`
instead:

``` r

tinytrail(
  description = "Clean and reshape survey data",
  extra_hooks = list(fn = "mypackage::save_report", arg = "path")
)
```

## Adding a data dictionary

[`tinytrail_dict()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_dict.md)
is optional. Pipe a data frame into it to capture its column names and
sample values:

``` r

survey <- read.csv("data/raw/survey.csv")

survey |>
  tinytrail_dict()
```

The entry is stored under the calling script in the trail file, named
after the data frame:

``` yaml
data_dictionary:
  01_clean.R:
    survey:
      columns:
        'id': [1, 2, 3, 4, 5]
        'age': [34, 52, 28, 41, 37]
        'response': ['yes', 'no', 'yes', 'yes', 'no']
```

To omit sample values and record only column names, use
`sample_values = FALSE`:

``` r

survey |>
  tinytrail_dict(sample_values = FALSE)
```

## Options

### Leave files out

Files that are only saved for a moment, or that are not worth keeping
track of, can be left out of the trail. Give a part of their file names
to `ignore`:

``` r

tinytrail(
  description = "Clean and reshape survey data",
  ignore      = "_tmp_"
)
```

Any file with `_tmp_` in its name is then left out. The text is matched
exactly as written, upper and lower case matter, and folder names are
not checked. Use `c("_tmp_", ".part")` for several.

For patterns, use `regex()` from the stringr package:

``` r

tinytrail(
  description = "Clean and reshape survey data",
  ignore      = stringr::regex("^test_[0-9]+")
)
```

To combine plain text and patterns, put them in a
[`list()`](https://rdrr.io/r/base/list.html).
[`c()`](https://rdrr.io/r/base/c.html) would turn the patterns into
plain text:

``` r

tinytrail(
  description = "Clean and reshape survey data",
  ignore      = list("_tmp_", stringr::regex("draft", ignore_case = TRUE))
)
```

Files wrapped in
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
are always recorded.

### Turn automatic recording off

To record only the files you choose, set `auto = FALSE` and wrap those
paths in
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md):

``` r

tinytrail("Export selected results", auto = FALSE)

write.csv(survey, "results/check.csv")                      # not recorded
write.csv(survey, tinytrail_write("results/survey.csv"))    # recorded
```

### Pin a script to the top

Pin an important script to the top of the trail — useful for a `main.R`
that sources other scripts:

``` r

tinytrail(
  description = "Master data preparation",
  data_source = "Admin registry (Statistics Sweden)",
  pin_to_top  = TRUE
)
```
