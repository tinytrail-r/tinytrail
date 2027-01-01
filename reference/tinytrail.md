# Register a script in the project trail

Call once near the top of every script. That is all most scripts need:
it creates or updates the script's entry in `_tinytrail.yaml`, and files
you then save with common functions such as
[`write.csv()`](https://rdrr.io/r/utils/write.table.html),
[`saveRDS()`](https://rdrr.io/r/base/readRDS.html) and
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html)
are recorded automatically.

## Usage

``` r
tinytrail(
  description,
  data_source = NULL,
  pin_to_top = FALSE,
  record_runtime = NULL,
  name = NULL,
  auto = TRUE,
  extra_hooks = NULL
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

  Character. Override the auto-detected script name. Intended for use in
  tests and non-standard execution environments where auto-detection is
  unavailable.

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

## Value

`name` (the script name), invisibly. Called for its side effect of
creating or updating the YAML trail file in the project root.

## Functions recorded automatically

- **Base R:** [`write.csv()`](https://rdrr.io/r/utils/write.table.html),
  [`write.csv2()`](https://rdrr.io/r/utils/write.table.html),
  [`write.table()`](https://rdrr.io/r/utils/write.table.html),
  [`saveRDS()`](https://rdrr.io/r/base/readRDS.html),
  [`save()`](https://rdrr.io/r/base/save.html)

- **Graphics devices:** [`png()`](https://rdrr.io/r/grDevices/png.html),
  [`jpeg()`](https://rdrr.io/r/grDevices/png.html),
  [`tiff()`](https://rdrr.io/r/grDevices/png.html),
  [`bmp()`](https://rdrr.io/r/grDevices/png.html),
  [`pdf()`](https://rdrr.io/r/grDevices/pdf.html),
  [`cairo_pdf()`](https://rdrr.io/r/grDevices/cairo.html),
  [`svg()`](https://rdrr.io/r/grDevices/cairo.html),
  [`postscript()`](https://rdrr.io/r/grDevices/postscript.html)

- **ggplot2:** `ggsave()`

- **readr:** `write_csv()`, `write_tsv()`, `write_delim()`,
  `write_rds()`

- **data.table:** `fwrite()`

- **writexl:** `write_xlsx()`

- **openxlsx:** `saveWorkbook()`

- **haven:** `write_sav()`, `write_dta()`, `write_sas()`

- **arrow:** `write_parquet()`, `write_feather()`

- **jsonlite:** `write_json()`

- **yaml:** `write_yaml()`

- **tinytable:** `save_tt()`

- **kableExtra:** `save_kable()`

If you save with another function, add it with `extra_hooks` or wrap the
file path in
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md).
Also use
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
when you save through a connection such as
[`gzfile()`](https://rdrr.io/r/base/connections.html), because only file
paths given as text are recorded automatically.

## See also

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
#> agg_record_19addb984fa 
#>                      2 
# }
```
