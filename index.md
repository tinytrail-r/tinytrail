# tinytrail

[![CRAN
status](https://www.r-pkg.org/badges/version/tinytrail)](https://CRAN.R-project.org/package=tinytrail)

**tinytrail** is a lightweight R package with no dependencies that
leaves a ‘tiny trail’ of human- and AI-readable records about each
script’s outputs, making it effortless to keep track of small to
medium-sized projects.

## Installation

``` r

install.packages("tinytrail")

# Development version from GitHub:
pak::pak("tinytrail-r/tinytrail")
```

## Usage

Call
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
once near the top of each script. That’s it: files you save with common
functions are recorded automatically.

``` r

library(tinytrail)

tinytrail(
  description = "Clean and summarise survey data",
  data_source = "Current Population Survey (BLS)"
)

dat <- read.csv("data/raw/survey.csv")

write.csv(dat, "output/clean.csv")   # recorded automatically

png("output/age_dist.png")           # recorded automatically
hist(dat$age, main = "Age distribution")
dev.off()

tinytrail_the_end()                  # optional: records script_runtime
```

[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
detects the script name and creates or updates `_tinytrail.yaml`:

``` yaml
# Project trail written by the R package tinytrail 0.2.0.
# Learn more: https://tinytrail-r.github.io/tinytrail/
scripts:
  01_clean.R:
    description: Clean and summarise survey data
    data_source: Current Population Survey (BLS)
    first_run: '2026-06-27 09:00'
    latest_run: '2026-06-27 09:01'
    script_runtime: 0.2 min
    n_outputs: 2
    outputs:
    - output/age_dist.png
    - output/clean.csv
```

Optionally, pipe data frames through
[`tinytrail_dict()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_dict.md)
to capture column names and sample values:

``` r

# ... cleaning and preparing data ...

dat |>
  tinytrail_dict()
```

This adds a data dictionary entry to `_tinytrail.yaml`:

``` yaml
data_dictionary:
  01_clean.R:
    dat:
      columns:
        'id': [1, 2, 3, 4, 5]
        'age': [34, 52, 28, 41, 37]
        'response': ['yes', 'no', 'yes', 'yes', 'no']
```

### If a file isn’t recorded automatically

[`?tinytrail`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
lists the functions that are recorded automatically. If you save with
another function, wrap the file path in
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md).
It records the path and returns it unchanged:

``` r

cat(notes, file = tinytrail_write("output/notes.txt"))
```

If you use the same function often, add it once with `extra_hooks`
instead, giving the function and the name of its file path argument:

``` r

tinytrail(
  description = "Export results",
  extra_hooks = list(fn = "mypackage::save_report", arg = "path")
)
```

If you use a package whose save or write functions tinytrail doesn’t
track yet, please [open an
issue](https://github.com/tinytrail-r/tinytrail/issues) and name the
package and function. I’ll see what I can do as soon as possible.

### Turning automatic recording off

To record only the files you choose, set `auto = FALSE` and wrap those
paths in
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md):

``` r

tinytrail("Export selected results", auto = FALSE)

write.csv(dat, "output/check.csv")                     # not recorded
write.csv(dat, tinytrail_write("output/clean.csv"))    # recorded
```

![A pencil sketch of an alpine landscape with winding
trails](reference/figures/trail_sketch.png)
