# tinytrail: notes for Claude

Short, durable project knowledge. Keep this file under about 60 lines:
when you add something, remove or merge something outdated. No
changelogs (NEWS.md has those) and nothing the code already says
plainly.

## Working rules

- Default branch is `master`. Never push to it; work on a branch and
  open a draft PR. Tomas reviews, tests and merges himself.
- Suggestions in issues are ideas, not specs. Find the root cause, weigh
  alternatives, and say in the PR why you chose your fix.
- Pure R package, no compiled code. Keep it that way: Tomas installs PR
  branches without Rtools, from the GitHub
  `archive/refs/heads/<branch>.tar.gz` link.
- CRAN package: keep `R CMD check` clean. No Imports at all (#16); `::`
  calls to stats/utils in `R/` would need Imports, so use base R.

## Design decisions

- Runtime:
  [`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
  notes the start time and
  [`tinytrail_the_end()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_the_end.md),
  placed at the end of a script, writes one `script_runtime` field. The
  latest run wins. There is no render/interactive/script label (tried
  and reverted in \#11) and no automatic end detection: hooks on
  [`source()`](https://rdrr.io/r/base/source.html), knitr or R exit were
  removed in 0.2.0. `record_runtime` is deprecated and ignored.

- Entries are named by the script’s path relative to the project root
  (`a/clean.R`; plain `clean.R` in the root). Old entries named by file
  name only are taken over on the next run (`.adopt_old_entry()`). An
  explicit `name =` is used as is and never takes over an entry.

- Script name: a Quarto render knits a temporary `report.rmarkdown`, and
  rendering `script.R` knits `script.spin.Rmd`. Both must be recorded as
  the file the user wrote (`report.qmd`, `script.R`), so that a render
  and an interactive run share one trail entry (`.knitr_source_name()`
  in `R/detect.R`).

- Help texts lead with ease of use: one
  [`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
  call per script is enough.
  [`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
  is the fallback for what isn’t recorded automatically. The list in
  [`?recorded_functions`](https://tinytrail-r.github.io/tinytrail/reference/recorded_functions.md)
  (own page, Tomas’s choice) must match `.WRITE_HOOKS` in
  `R/auto_trail.R`.

- Recording works from that list because R has no general “file was
  saved” signal: packages write with their own compiled code, which no
  R-level hook sees. Packages are hooked when they load
  (`setHook(packageEvent())`), so
  [`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
  must never load one itself. Folder comparison was rejected.

- Automatic output recording only records files saved by the user’s own
  code. Writes from RStudio internals and from
  knitr/rmarkdown/evaluate/quarto (chunk figures, cache, plot previews)
  and session temp files are skipped (`.called_by_tooling()` in
  `R/auto_trail.R`). Explicit
  [`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
  calls are always recorded.

- [`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
  stores the recording in force (script, ignore, auto, hooks) in one
  option. When a [`source()`](https://rdrr.io/r/base/source.html)d
  script or rendered report ends, the caller’s recording is put back
  (`.resume_recording()`). Top-level recording stays on until R exits.

- `ignore` is plain text by default; patterns only through stringr’s
  `regex()`, recognised by its class so that stringr stays in Suggests.
  [`c()`](https://rdrr.io/r/base/c.html) drops that class, so a mix
  needs [`list()`](https://rdrr.io/r/base/list.html).

- Call-stack checks must return one value per frame: compare calls
  structurally (`identical(call[[1]], quote(source))`), never with
  [`deparse()`](https://rdrr.io/r/base/deparse.html), which returns
  several strings for multiline expressions (#9).

- Trail file I/O is our own YAML code (`R/yaml.R`), not the yaml package
  (#16). The writer copies
  [`yaml::as.yaml()`](https://yaml.r-lib.org/reference/as.yaml.html)
  layout and quoting but never wraps lines; the reader must keep reading
  files written by yaml (wrapped lines, `|` blocks) and give
  [`identical()`](https://rdrr.io/r/base/identical.html) results to
  [`yaml::read_yaml()`](https://yaml.r-lib.org/reference/read_yaml.html).
  Tests use yaml as the oracle (`read_trail()` in `helper-trail.R`). A
  file that can’t be parsed must error, never be overwritten. The
  version header is a YAML comment, not a key, so it never appears in
  the data.

## Known issues / open ideas

- \#7: `missing.count` option for
  [`tinytrail_dict()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_dict.md)
  (enhancement, open).
