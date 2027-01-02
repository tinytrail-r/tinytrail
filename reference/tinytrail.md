# Register a script in the project trail

Call `tinytrail()` once near the top of the script. It creates
`_tinytrail.yaml`, which records the output each script saves to your
hard drive. Files saved with common functions such as
[`write.csv()`](https://rdrr.io/r/utils/write.table.html),
[`saveRDS()`](https://rdrr.io/r/base/readRDS.html) and
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html)
are recorded automatically. For a full list, see [Functions recorded
automatically](https://tinytrail-r.github.io/tinytrail/reference/recorded_functions.md).
Any save function not in that list can be added using `extra_hooks`.

## Usage

``` r
tinytrail(
  description,
  data_source = NULL,
  pin_to_top = FALSE,
  record_runtime = NULL,
  name = NULL,
  auto = TRUE,
  extra_hooks = NULL,
  ignore = NULL
)
```

## Arguments

- description:

  Character. Description of what the script does.

- data_source:

  Character. Optional. Enter the sources of data used in this script —
  name the dataset or survey, not a file path (e.g.
  `"Current Population Survey (BLS)"`).

- pin_to_top:

  Logical. Pin this script to the top of the trail. Useful for a
  `main.R` that sources other scripts — keeps it visible at the top of
  `_tinytrail.yaml` regardless of alphabetical order. Default `FALSE`.

- record_runtime:

  Deprecated and ignored. To record how long a script takes, put
  [`tinytrail_the_end()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_the_end.md)
  at the end of the script.

- name:

  Character. Override the auto-detected script name, which is the
  script's path within the project (e.g. `"clean.R"` or
  `"survey/clean.R"`), so same-named scripts in different folders stay
  separate. Intended for use in tests and non-standard execution
  environments where auto-detection is unavailable.

- auto:

  Logical. Automatically intercept common write functions and record
  their output paths. Default `TRUE`. Set to `FALSE` to use explicit
  [`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
  calls instead.

- extra_hooks:

  A `list` with elements `fn` and `arg` specifying additional write
  functions to intercept when `auto = TRUE`. `fn` is a character vector
  of function names (`"my_save"` for a script-level function, which must
  be defined before `tinytrail()` is called, or `"pkg::fn"` for a
  package function). `arg` is a character vector of the corresponding
  file-path argument names. Functions from packages that are not
  installed are silently skipped.

- ignore:

  Character vector. Leave out automatically recorded files whose file
  name contains any of these strings, for example `ignore = "_tmp_"` for
  files that are only saved temporarily. The strings are matched as
  plain text, upper and lower case matter, and folder names are not
  checked. Files passed to
  [`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
  are always recorded.

  For patterns, use `regex()` from the stringr package, for example
  `ignore = stringr::regex("^test_[0-9]+")`, or
  `stringr::regex("draft", ignore_case = TRUE)` to ignore case. To
  combine patterns and plain text, use
  [`list()`](https://rdrr.io/r/base/list.html) and not
  [`c()`](https://rdrr.io/r/base/c.html), which would turn the patterns
  into plain text:
  `ignore = list("_tmp_", stringr::regex("^test_[0-9]+"))`.

## Value

`name` (the script name), invisibly, or `NULL` if the script name can't
be detected. Called for its side effect of creating or updating the YAML
trail file in the project root.

## See also

[Functions recorded
automatically](https://tinytrail-r.github.io/tinytrail/reference/recorded_functions.md)
for the full list,
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
for files that are not recorded automatically,
[`tinytrail_dict()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_dict.md)
to capture a data dictionary,
[`tinytrail_the_end()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_the_end.md)
to record the total runtime.

## Examples

``` r
# \donttest{
withr::with_tempdir({
  writeLines("Package: testproject\nVersion: 0.1.0", "DESCRIPTION")

  tinytrail(
    description    = "Clean and summarise survey data",
    data_source    = "Current Population Survey (BLS)",
    name           = "clean.R"
  )
  write.csv(mtcars, "clean.csv")
  png("age_dist.png"); hist(mtcars$mpg, main = "MPG"); dev.off()
})
#> agg_record_199752a6ee0e 
#>                       2 
# }
```
