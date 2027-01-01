# Public API: tinytrail(), tinytrail_write(), tinytrail_dict(), tinytrail_the_end()
#
# Sub-functions used exclusively by the public API are defined first.

.build_script_entry <- function(description, data_source, pin_to_top, first_run, now) {
  entry <- list(
    description = description,
    first_run   = first_run %||% now,
    latest_run  = now,
    outputs     = "none"
  )
  if (!is.null(data_source)) entry$data_source <- data_source
  if (pin_to_top) entry$pin_to_top <- TRUE
  entry
}

# Up to 0.2.0, entries were named by file name only. When a script in a
# subfolder first runs under its new name (a/clean.R), it takes over the old
# entry (clean.R): first_run is kept and the old entry is dropped. An entry
# that belongs to a script in the project root is left alone.
.adopt_old_entry <- function(registry, name, root) {
  old <- basename(name)
  if (old == name || is.null(registry$scripts[[old]]) ||
      !is.null(registry$scripts[[name]]$first_run) ||
      file.exists(file.path(root, old))) return(registry)
  registry$scripts[[name]]        <- registry$scripts[[old]]
  registry$scripts[[old]]         <- NULL
  registry$data_dictionary[[old]] <- NULL
  registry
}

.sort_scripts <- function(scripts) {
  all_names <- names(scripts)
  pinned    <- all_names[vapply(scripts[all_names], \(s) isTRUE(s$pin_to_top), logical(1))]
  rest      <- sort(all_names[!all_names %in% pinned])
  lapply(scripts[c(pinned, rest)], .order_registry_entry)
}

#' Register a script in the project trail
#'
#' Call `tinytrail()` once near the top of the script. It creates
#' `_tinytrail.yaml`, which records the output each script saves to your hard
#' drive. Files saved with common functions such as `write.csv()`, `saveRDS()`
#' and `ggplot2::ggsave()` are recorded automatically. For a full list, see
#' [Functions recorded automatically][recorded_functions]. Any save function not
#' in that list can be added using `extra_hooks`.
#'
#' @param description Character. Description of what the script does.
#' @param data_source Character. Optional. Enter the sources of data used in
#'   this script — name the dataset or survey, not a file path
#'   (e.g. `"Current Population Survey (BLS)"`).
#' @param pin_to_top Logical. Pin this script to the top of the trail. Useful
#'   for a `main.R` that sources other scripts — keeps it visible at the top of
#'   `_tinytrail.yaml` regardless of alphabetical order. Default `FALSE`.
#' @param record_runtime Deprecated and ignored. To record how long a script
#'   takes, put [tinytrail_the_end()] at the end of the script.
#' @param name Character. Override the auto-detected script name, which is the
#'   script's path within the project (e.g. `"clean.R"` or `"survey/clean.R"`),
#'   so same-named scripts in different folders stay separate. Intended for
#'   use in tests and non-standard execution environments where auto-detection
#'   is unavailable.
#' @param auto Logical. Automatically intercept common write functions and
#'   record their output paths. Default `TRUE`. Set to `FALSE` to use explicit
#'   `tinytrail_write()` calls instead.
#' @param extra_hooks A `list` with elements `fn` and `arg` specifying
#'   additional write functions to intercept when `auto = TRUE`. `fn` is a
#'   character vector of function names (`"my_save"` for a script-level
#'   function, which must be defined before `tinytrail()` is called, or
#'   `"pkg::fn"` for a package function). `arg` is a character
#'   vector of the corresponding file-path argument names. Functions from
#'   packages that are not installed are silently skipped.
#' @param ignore Character vector. Leave out automatically recorded files whose
#'   file name contains any of these strings, for example `ignore = "_tmp_"` for
#'   files that are only saved temporarily. The strings are matched as plain
#'   text, upper and lower case matter, and folder names are not checked. Files
#'   passed to [tinytrail_write()] are always recorded.
#'
#'   For patterns, use `regex()` from the stringr package, for example
#'   `ignore = stringr::regex("^test_[0-9]+")`, or
#'   `stringr::regex("draft", ignore_case = TRUE)` to ignore case. To combine
#'   patterns and plain text, use `list()` and not `c()`, which would turn the
#'   patterns into plain text:
#'   `ignore = list("_tmp_", stringr::regex("^test_[0-9]+"))`.
#'
#' @returns `name` (the script name), invisibly, or `NULL` if the script name
#'   can't be detected. Called for its side effect of creating or updating the
#'   YAML trail file in the project root.
#' @seealso [Functions recorded automatically][recorded_functions] for the full list,
#'   [tinytrail_write()] for files that are not recorded automatically,
#'   [tinytrail_dict()] to capture a data dictionary,
#'   [tinytrail_the_end()] to record the total runtime.
#' @export
#'
#' @examples
#' \donttest{
#' withr::with_tempdir({
#'   writeLines("Package: testproject\nVersion: 0.1.0", "DESCRIPTION")
#'
#'   tinytrail(
#'     description    = "Clean and summarise survey data",
#'     data_source    = "Current Population Survey (BLS)",
#'     name           = "clean.R"
#'   )
#'   write.csv(mtcars, "clean.csv")
#'   png("age_dist.png"); hist(mtcars$mpg, main = "MPG"); dev.off()
#' })
#' }
tinytrail <- function(description,
                      data_source  = NULL,
                      pin_to_top   = FALSE,
                      record_runtime = NULL,
                      name         = NULL,
                      auto         = TRUE,
                      extra_hooks  = NULL,
                      ignore       = NULL) {
  if (!is.null(record_runtime)) {
    warning(
      "tinytrail(): `record_runtime` is deprecated and ignored. ",
      "Put tinytrail_the_end() at the end of the script to record the runtime.",
      call. = FALSE
    )
  }

  root     <- .find_root()
  detected <- is.null(name)
  name     <- name %||% .get_current_script_name(root)
  if (is.null(name)) {
    message("tinytrail: could not detect script name; run via source()")
    return(invisible(NULL))
  }

  registry_path <- file.path(root, .REGISTRY_FILENAME)

  registry <- .read_or_init_registry(registry_path)
  if (detected) registry <- .adopt_old_entry(registry, name, root)
  now      <- format(Sys.time(), "%Y-%m-%d %H:%M")
  entry    <- .build_script_entry(
    description = description,
    data_source = data_source,
    pin_to_top  = pin_to_top,
    first_run   = registry$scripts[[name]]$first_run,
    now         = now
  )
  registry$scripts[[name]]         <- entry
  registry$data_dictionary[[name]] <- NULL

  if (sample(.TIP_FREQUENCY, 1L) == 1L) {
    message(
      "tinytrail tip: place tinytrail() at the very top of '", name, "' ",
      "(before library() calls) so tinytrail_the_end() measures the full script."
    )
  }

  registry$scripts <- .sort_scripts(registry$scripts)
  .write_registry(registry, registry_path)

  .runtime_starts[[name]] <- Sys.time()

  source_idx <- .source_frame_idx()
  frame  <- if (length(source_idx) > 0L) sys.frame(source_idx[length(source_idx)])
  caller <- getOption(".tinytrail_recording")
  # A script that calls tinytrail() twice is not its own caller
  again  <- !is.null(frame) && identical(caller$frame, frame)
  .start_recording(list(
    script = name, registry_path = registry_path, ignore = .ignore_patterns(ignore),
    auto = auto, extra_hooks = extra_hooks, frame = frame
  ))
  if (!is.null(frame) && !again) {
    # When source() ends, go back to what was recorded before it
    do.call(
      on.exit,
      list(bquote(.(.resume_recording)(.(caller))), add = TRUE, after = TRUE),
      envir = frame
    )
  }
  # Rscript / interactive: recording stays on until R exits

  invisible(name)
}

#' Record an output file path in the trail
#'
#' Most scripts don't need this function: [tinytrail()] already records files
#' saved with common functions such as `write.csv()`, `saveRDS()` and
#' `ggplot2::ggsave()`. Use `tinytrail_write()` when the default doesn't pick
#' up a file.
#'
#' Use it when:
#' * the save function is not in the list of
#'   [functions recorded automatically][recorded_functions], for example `cat()`;
#' * you save through a connection such as `gzfile()`;
#' * you turned automatic recording off with `tinytrail(auto = FALSE)`.
#'
#' Wrap it around the file path. It records the path and returns it unchanged,
#' so it fits inside any save call. Wrapping a file that is also recorded
#' automatically does no harm: it is listed once.
#'
#' Requires `tinytrail()` to have been called first in the same session.
#'
#' @param file Character. Path to the output file.
#'
#' @return `file`, invisibly.
#' @seealso [tinytrail()] to initialise the trail, [tinytrail_dict()] to
#'   capture a data dictionary.
#' @export
#'
#' @examples
#' \donttest{
#' withr::with_tempdir({
#'   writeLines("Package: testproject\nVersion: 0.1.0", "DESCRIPTION")
#'
#'   tinytrail("Process raw data", name = "analysis.R")
#'   write.csv(mtcars, "clean.csv")  # recorded automatically
#'   cat("Some notes", file = tinytrail_write("notes.txt"))
#' })
#' }
tinytrail_write <- function(file) {
  script_name <- getOption(".tinytrail_current_script")

  if (is.null(script_name)) {
    .warn_no_tinytrail(
      script_name   = .get_current_script_name() %||% "<unknown script>",
      registry_path = .registry_path()
    )
    return(invisible(file))
  }

  tryCatch({
    registry_path <- .registry_path()
    if (!file.exists(registry_path)) return(invisible(file))

    root     <- .find_root()
    # With the slash: project/ is not the start of project_out/a.csv
    prefix   <- sub("/*$", "/", root)
    rel_file <- if (startsWith(file, prefix)) substring(file, nchar(prefix) + 1L) else file

    registry     <- .read_registry(registry_path)
    existing_raw <- registry$scripts[[script_name]]$outputs %||% list()
    existing <- if (identical(existing_raw, "none") || length(existing_raw) == 0) {
      character(0)
    } else {
      as.character(unlist(existing_raw))
    }

    all_out <- unique(c(existing, rel_file))
    outputs <- all_out[order(dirname(all_out),
                             startsWith(basename(all_out), .SENSITIVITY_PREFIX),
                             basename(all_out))]

    registry$scripts[[script_name]]$outputs <- outputs
    registry$scripts[[script_name]]$n_outputs <- length(outputs)
    registry$scripts <- lapply(registry$scripts, .order_registry_entry)
    .write_registry(registry, registry_path)
  }, error = function(e) {
    message("tinytrail: could not record '", basename(file), "': ", conditionMessage(e))
  })

  invisible(file)
}

#' Add a data frame to the project data dictionary
#'
#' Place at the end of a read/clean pipeline to capture column names and
#' optionally sample values. Returns the data frame unchanged.
#'
#' Column names should be unique. If some are repeated, you get a warning and the
#' repeated ones are numbered in the trail (`id`, `id.1`).
#'
#' Requires `tinytrail()` to have been called first in the same session.
#'
#' @param df A data frame.
#' @param df_name Character. Label for this entry in the data dictionary.
#'   Defaults to the variable name of `df` as written in the calling code
#'   (e.g. `mtcars |> tinytrail_dict()` records as `"mtcars"`). Override when
#'   the expression is not a simple name or when you need a custom label.
#' @param sample_values Logical. Record up to 5 randomly chosen values per column.
#'   Default `TRUE`.
#' @param sample_string_length Integer or `Inf`. Maximum characters per sample value
#'   before truncating with `"..."`. Default `18L`.
#'
#' @return `df`, invisibly.
#' @seealso [tinytrail()] to initialise the trail.
#' @export
#'
#' @examples
#' \donttest{
#' withr::with_tempdir({
#'   writeLines("Package: testproject\nVersion: 0.1.0", "DESCRIPTION")
#'
#'   tinytrail("Analyse data", name = "analysis.R")
#'   dat <- mtcars |> tinytrail_dict(df_name = "cars")
#' })
#' }
tinytrail_dict <- function(df, df_name = NULL, sample_values = TRUE, sample_string_length = 18L) {
  script_name <- getOption(".tinytrail_current_script")

  if (is.null(script_name)) {
    .warn_no_tinytrail(
      script_name   = .get_current_script_name() %||% "<unknown script>",
      registry_path = .registry_path()
    )
    return(invisible(df))
  }

  if (!is.data.frame(df)) stop("tinytrail_dict() requires a data frame.")

  registry_path <- .registry_path()
  if (!file.exists(registry_path)) return(invisible(df))

  registry <- .read_registry(registry_path)
  if (is.null(registry$data_dictionary))
    registry$data_dictionary <- list()
  if (is.null(registry$data_dictionary[[script_name]]))
    registry$data_dictionary[[script_name]] <- list()

  auto_name <- deparse(substitute(df))
  dict_name <- if (!is.null(df_name)) {
    df_name
  } else if (grepl("^[A-Za-z._][A-Za-z0-9._]*$", auto_name)) {
    auto_name
  } else {
    n <- length(registry$data_dictionary[[script_name]])
    paste0("input_", n + 1L)
  }

  if (!is.null(registry$data_dictionary[[script_name]][[dict_name]])) {
    warning(
      "tinytrail_dict(): '", dict_name, "' already recorded for '", script_name,
      "' -- overwriting. Rename the data frame or use df_name to distinguish stages.",
      call. = FALSE
    )
  }

  # Two columns with the same name would be the same key twice, which makes the
  # trail unreadable. make.unique() never picks a name that is already in use.
  col_names <- names(df)
  if (anyDuplicated(col_names)) {
    repeated  <- duplicated(col_names)
    listed    <- make.unique(as.character(col_names))
    warning(
      "tinytrail_dict(): '", dict_name, "' has duplicate column names: ",
      paste0("'", unique(col_names[repeated]), "'", collapse = ", "),
      ". The repeated ones are listed in the trail as ",
      paste0("'", listed[repeated], "'", collapse = ", "),
      ". Your data frame is not changed.",
      call. = FALSE
    )
    col_names <- listed
  }

  entry <- list(
    columns = if (sample_values) {
      samples <- lapply(df, \(col) lapply(as.list(col[sample(length(col), min(.DICT_SAMPLE_N, length(col)))]),
                                          \(v) .truncate_sample_value(v, sample_string_length)))
      names(samples) <- col_names
      samples
    } else {
      as.list(col_names)
    }
  )

  registry$data_dictionary[[script_name]][[dict_name]] <- entry
  .write_registry(registry, registry_path)

  invisible(df)
}

#' Record the total runtime of a script
#'
#' Sometimes it's nice to know the total runtime. Add `tinytrail_the_end()`
#' at the end of the script; it records the time between [tinytrail()] and
#' this marker as `script_runtime` in `_tinytrail.yaml`.
#'
#' Caveat: if you run the code line by line, the time may not be reliable,
#' because it then includes any pauses between lines.
#'
#' @return The runtime in minutes, invisibly.
#' @seealso [tinytrail()] to initialise the trail.
#' @export
#'
#' @examples
#' \donttest{
#' withr::with_tempdir({
#'   writeLines("Package: testproject\nVersion: 0.1.0", "DESCRIPTION")
#'
#'   tinytrail("Slow analysis", name = "analysis.R")
#'   Sys.sleep(1)
#'   tinytrail_the_end()
#' })
#' }
tinytrail_the_end <- function() {
  # Prefer the script this marker sits in, so that tinytrail_the_end() in a
  # main.R that sources other scripts records main.R, not the last sourced one.
  detected    <- .get_current_script_name(dirname(.registry_path()))
  script_name <- if (!is.null(detected) && !is.null(.runtime_starts[[detected]])) {
    detected
  } else {
    getOption(".tinytrail_current_script")
  }
  start <- if (!is.null(script_name)) .runtime_starts[[script_name]]

  if (is.null(start)) {
    .warn_no_tinytrail(
      script_name   = .get_current_script_name() %||% "<unknown script>",
      registry_path = .registry_path()
    )
    return(invisible(NULL))
  }

  elapsed_min <- round(as.numeric(difftime(Sys.time(), start, units = "mins")), 1)

  registry_path <- .registry_path()
  if (file.exists(registry_path)) {
    registry <- .read_registry(registry_path)
    if (!is.null(registry$scripts[[script_name]])) {
      registry$scripts[[script_name]]$script_runtime <- sprintf("%.1f min", elapsed_min)
      registry$scripts <- lapply(registry$scripts, .order_registry_entry)
      .write_registry(registry, registry_path)
    }
  }
  message(script_name, ": ", sprintf("%.1f min", elapsed_min), " runtime")

  invisible(elapsed_min)
}
