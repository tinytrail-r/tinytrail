# Context detection: where and how is the current script running?

# Frame numbers of active source() calls on the call stack.
# Matches the function part of each call structurally (`source`, `base::source`
# or `base:::source`). deparse() is avoided on purpose: it returns several
# strings for multiline function expressions (e.g. anonymous functions), which
# broke vapply(..., logical(1)) -- see issue #9.
.source_frame_idx <- function() {
  is_source <- function(call) {
    fn <- call[[1L]]
    if (is.symbol(fn)) return(identical(fn, quote(source)))
    is.call(fn) && length(fn) == 3L &&
      (identical(fn[[1L]], quote(`::`)) || identical(fn[[1L]], quote(`:::`))) &&
      identical(fn[[2L]], quote(base)) && identical(fn[[3L]], quote(source))
  }
  which(vapply(sys.calls(), is_source, logical(1)))
}

# Frame numbers of active knitr::knit() calls, which rmarkdown::render() also goes
# through. Child documents (knit_child()) are part of their report: left out.
.knit_frame_idx <- function() {
  if (!isNamespaceLoaded("knitr")) return(integer(0))
  knitr   <- asNamespace("knitr")
  parents <- sys.parents()
  calls_fn <- function(k, fn) k > 0L && identical(sys.function(k), fn)
  Filter(\(k) calls_fn(k, knitr$knit) && !calls_fn(parents[k], knitr$knit_child),
         seq_along(parents))
}

# Frame of the script or report that is running now: the innermost source() or
# knit() call. NULL for Rscript and interactive use.
.script_frame <- function() {
  idx <- c(.source_frame_idx(), .knit_frame_idx())
  if (length(idx) > 0L) sys.frame(max(idx))
}

# Path of the innermost source()d file, or NULL. With source(chdir = TRUE) a
# relative path refers to the folder R was in before the change (`owd`). Also NULL
# when that file is rendering a report, because then the report is the script.
.sourced_path <- function() {
  idx <- .source_frame_idx()
  if (length(idx) == 0L || any(.knit_frame_idx() > max(idx))) return(NULL)
  frame <- sys.frame(idx[length(idx)])
  path  <- if (is.character(frame$ofile)) frame$ofile
            else if (is.character(frame$file)) frame$file
            else NULL
  if (is.null(path) || !nzchar(path)) return(NULL)
  owd <- get0("owd", envir = frame, inherits = FALSE)
  if (is.character(owd) && !is.na(owd) && !.is_absolute_path(path))
    path <- file.path(owd, path)
  path
}

.is_absolute_path <- function(path) grepl("^(/|~|[A-Za-z]:|\\\\)", path)

.script_dir <- function() {
  path <- .sourced_path()
  if (!is.null(path)) return(dirname(normalizePath(path, mustWork = FALSE)))
  if (requireNamespace("knitr", quietly = TRUE)) {
    input <- tryCatch(knitr::current_input(dir = TRUE), error = function(e) NULL)
    if (is.character(input) && nzchar(input))
      return(dirname(normalizePath(input, mustWork = FALSE)))
  }
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg) > 0) {
    path <- sub("^--file=", "", file_arg[[1L]])
    return(dirname(normalizePath(path, mustWork = FALSE)))
  }
  NULL
}

# Path of the running script as the user wrote it, or NULL.
.get_current_script_path <- function() {
  # 1. source() call stack -- standard usage
  path <- .sourced_path()
  if (!is.null(path)) return(path)
  # 2. knitr / Quarto rendering
  if (requireNamespace("knitr", quietly = TRUE)) {
    input <- tryCatch(knitr::current_input(dir = TRUE), error = function(e) NULL)
    if (is.character(input) && nzchar(input))
      return(file.path(dirname(input), .knitr_source_name(input)))
  }
  # 3. Rscript path/to/script.R
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg) > 0) return(sub("^--file=", "", file_arg[[1L]]))
  # 4. RStudio interactive fallback
  if (requireNamespace("rstudioapi", quietly = TRUE) && rstudioapi::isAvailable()) {
    path <- tryCatch(rstudioapi::getSourceEditorContext()$path, error = function(e) NULL)
    if (is.character(path) && nzchar(path)) return(path)
  }
  NULL
}

# Name of the running script's trail entry: its path relative to the project
# root, so that a/clean.R and b/clean.R are separate entries.
.get_current_script_name <- function(root = .find_root()) {
  path <- .get_current_script_path()
  if (is.null(path)) NULL else .relative_script_name(path, root)
}

# `path` relative to `root`, with forward slashes on every platform. Just the
# file name when the file is outside `root` or can't be found (e.g. a relative
# source() path after the script called setwd()).
.relative_script_name <- function(path, root) {
  norm <- function(p) normalizePath(p, winslash = "/", mustWork = FALSE)
  path   <- norm(path)
  prefix <- sub("/*$", "/", norm(root))
  fold   <- if (.Platform$OS.type == "windows") tolower else identity
  if (startsWith(fold(path), fold(prefix))) substring(path, nchar(prefix) + 1L)
  else basename(path)
}

# Map the file knitr is processing back to the file the user wrote.
# Quarto knits a temporary copy of report.qmd called report.rmarkdown, and
# rendering a plain script.R knits script.spin.Rmd. Without this mapping a
# render and an interactive run (which sees report.qmd) create two entries.
.knitr_source_name <- function(input) {
  base <- basename(input)
  dir  <- dirname(input)
  if (grepl("\\.rmarkdown$", base, ignore.case = TRUE)) {
    stem       <- sub("\\.rmarkdown$", "", base, ignore.case = TRUE)
    candidates <- paste0(stem, c(".qmd", ".Rmd", ".rmd", ".R", ".r"))
  } else if (grepl("\\.spin\\.Rmd$", base, ignore.case = TRUE)) {
    stem       <- sub("\\.spin\\.Rmd$", "", base, ignore.case = TRUE)
    candidates <- paste0(stem, c(".R", ".r"))
  } else {
    return(base)
  }
  found <- candidates[file.exists(file.path(dir, candidates))]
  if (length(found) > 0L) found[[1L]] else candidates[[1L]]
}
