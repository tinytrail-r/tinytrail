# tinytrail 0.3.0

## New features

* `tinytrail()` now records files saved with about 180 more functions for plots, tables and data files, including nanoparquet, openxlsx2, xlsx, `rio::export()`, gt, flextable, officer, texreg, Cairo, magick, ragg, svglite, sf, terra, fst, qs2, `writeLines()` and `sink()`. See `?recorded_functions` for the full list.
* `tinytrail()` has a new argument `ignore`: files whose name contains one of these strings, such as `ignore = "_tmp_"`, are left out of the trail. For patterns, use stringr's `regex()`, as in `ignore = stringr::regex("^test_[0-9]+")`. Combine both with `list()`.
* `tinytrail()` starts faster. It no longer loads the packages it can record from; each one is set up when your script loads it.
* tinytrail no longer depends on any package: it reads and writes `_tinytrail.yaml` itself, and `yaml` moved from Imports to Suggests. Existing trail files are read as before. On the first run after the upgrade the file gets a two-line comment header naming the tinytrail version, and values that `yaml` had wrapped over several lines are written on one line; nothing else in the file changes (#16).

## Changes

* Files that packages save in their own data and cache folders, such as downloaded fonts, are not recorded.
* Scripts with the same file name in different folders now get separate trail entries. Entries are named by the script's path within the project (`survey/clean.R`) instead of the file name only (`clean.R`), so they no longer overwrite each other. Scripts in the project root keep their plain name. The first time a script in a subfolder runs after the update, it takes over its old entry and keeps its `first_run` date.
* A trail file that can't be read now stops with a message naming the line, and the file is left untouched.
* A trail written by a newer tinytrail gives a message suggesting an update.

## Bug fixes

* When a script calls `tinytrail()` and then runs another script with `source()` that also calls it, files saved after that are now recorded under the first script. Before, they were not recorded. The same goes for a report that is rendered with `rmarkdown::render()`: before, those files were recorded under the report.
* `tinytrail(auto = FALSE)` now also turns off recording that is still on from an earlier script. In a script run with `source()`, it only affects that script.
* A file in a folder whose path starts with the project's path, such as `survey_out/` next to the project `survey/`, is now listed with its full path. Before, the start of the folder name was cut off.
* Files are now recorded when you call `tinytrail::tinytrail()` without `library(tinytrail)`. Before, nothing was recorded.
* `ggsave(path = )` is now recorded with its folder.
* Data dictionary entries for script or data frame names containing `: ` are now written as valid YAML (#16).
* Line breaks in data dictionary values and column names are now kept. Before, a line break in a value was read back as a space, and one in a column name made the trail unreadable.
* `tinytrail_dict()` now gives a warning when a data frame has duplicate column names, and numbers the repeated ones in the trail (`id`, `id.1`). Before, they made the trail unreadable.
* `tinytrail_dict()` no longer stops with an error when a text or factor column has missing values.

# tinytrail 0.2.0

## New features

* New `tinytrail_the_end()`: put it at the end of a script to record the time since `tinytrail()` as `script_runtime` (#12).

## Deprecations

* The `record_runtime` argument of `tinytrail()` is deprecated and ignored (it gives a warning if set). `tinytrail()` no longer tries to detect when a script ends, so it no longer prints "runtime tracking requires source() ..." (#12).

## Bug fixes

* `tinytrail_write()` and the automatic hooks now record outputs written from inside anonymous functions, `lapply()`/`vapply()` and Quarto chunks, instead of failing with "values must be length 1" (#9).
* Automatic recording now only records files saved by the user's own code. Writes made by RStudio, knitr, rmarkdown, evaluate and Quarto (chunk figures, cache, plot previews) and files in R's session temp folder are skipped (#9).
* Rendering with Quarto (`report.rmarkdown`) or rendering a plain script (`script.spin.Rmd`) now records the source file name (`report.qmd`, `script.R`), so a render and an interactive run update the same entry instead of creating duplicates (#13).

# tinytrail 0.1.0

* Initial release (renamed from `tinylog`).
* `tinytrail()` registers a script in the project YAML trail and optionally records elapsed runtime.
* `tinytrail_write()` wraps any save call to log the output file path under the calling script's trail entry.
* `tinytrail_dict()` captures column names and sample values for input data frames.
