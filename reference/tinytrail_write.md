# Record an output file path in the trail

Most scripts don't need this function:
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
already records files saved with common functions such as
[`write.csv()`](https://rdrr.io/r/utils/write.table.html),
[`saveRDS()`](https://rdrr.io/r/base/readRDS.html) and
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html).
Use `tinytrail_write()` when the default doesn't pick up a file.

## Usage

``` r
tinytrail_write(file)
```

## Arguments

- file:

  Character. Path to the output file.

## Value

`file`, invisibly.

## Details

Use it when:

- the save function is not in the list of [functions recorded
  automatically](https://tinytrail-r.github.io/tinytrail/reference/recorded_functions.md),
  for example [`cat()`](https://rdrr.io/r/base/cat.html);

- you save through a connection such as
  [`gzfile()`](https://rdrr.io/r/base/connections.html);

- you turned automatic recording off with `tinytrail(auto = FALSE)`.

Wrap it around the file path. It records the path and returns it
unchanged, so it fits inside any save call. Wrapping a file that is also
recorded automatically does no harm: it is listed once.

Requires
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
to have been called first in the same session.

## See also

[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
to initialise the trail,
[`tinytrail_dict()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_dict.md)
to capture a data dictionary.

## Examples

``` r
# \donttest{
withr::with_tempdir({
  writeLines("Package: testproject\nVersion: 0.1.0", "DESCRIPTION")

  tinytrail("Process raw data", name = "analysis.R")
  write.csv(mtcars, "clean.csv")  # recorded automatically
  cat("Some notes", file = tinytrail_write("notes.txt"))
})
# }
```
