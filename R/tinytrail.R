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
#' Call once near the top of every script. That is all most scripts need: it
#' creates or updates the script's entry in `_tinytrail.yaml`, and files you
#' then save with common functions such as `write.csv()`, `saveRDS()` and
#' `ggplot2::ggsave()` are recorded automatically.
#'
#' @section Functions recorded automatically:
#' Base R and graphics:
#' * **Base R:** `write.csv()`, `write.csv2()`, `write.table()`, `saveRDS()`,
#'   `save()`, `write()`, `writeLines()`, `dput()`, `dump()`, `sink()`
#' * **Graphics devices:** `png()`, `jpeg()`, `tiff()`, `bmp()`, `pdf()`,
#'   `cairo_pdf()`, `cairo_ps()`, `svg()`, `postscript()`, `bitmap()`
#' * **ragg:** `agg_png()`, `agg_jpeg()`, `agg_tiff()`, `agg_webp()`, `agg_ppm()`
#' * **Cairo:** `Cairo()`, `CairoPNG()`, `CairoJPEG()`, `CairoTIFF()`,
#'   `CairoPDF()`, `CairoSVG()`, `CairoPS()`
#' * **svglite, ggiraph, devEMF, tikzDevice:** `svglite()`, `dsvg()`, `emf()`,
#'   `tikz()`
#' * **ggplot2:** `ggsave()`
#' * **cowplot:** `save_plot()`, `ggsave2()`
#' * **gganimate:** `anim_save()`
#' * **gifski:** `gifski()`, `save_gif()`
#' * **animation:** `saveGIF()`, `saveVideo()`, `saveHTML()`
#' * **av:** `av_encode_video()`, `av_capture_graphics()`
#' * **DiagrammeR:** `export_graph()`
#' * **rgl:** `writeOBJ()`, `writeSTL()`, `writePLY()`, `rgl.postscript()`
#' * **rsvg:** `rsvg_png()`, `rsvg_webp()`, `rsvg_pdf()`, `rsvg_svg()`,
#'   `rsvg_ps()`, `rsvg_eps()`
#' * **magick:** `image_write()`, `image_write_gif()`, `image_write_video()`
#' * **png, jpeg, tiff, webp:** `writePNG()`, `writeJPEG()`, `writeTIFF()`,
#'   `write_webp()`
#' * **ijtiff, pixmap:** `write_tif()`, `write.pnm()`
#'
#' Data:
#' * **readr:** `write_csv()`, `write_csv2()`, `write_tsv()`, `write_delim()`,
#'   `write_excel_csv()`, `write_excel_csv2()`, `write_rds()`, `write_lines()`,
#'   `write_file()`
#' * **vroom:** `vroom_write()`, `vroom_write_lines()`
#' * **data.table:** `fwrite()`
#' * **nanoparquet:** `write_parquet()`, `append_parquet()`
#' * **arrow:** `write_parquet()`, `write_feather()`, `write_ipc_file()`,
#'   `write_ipc_stream()`, `write_csv_arrow()`, and the folders written by
#'   `write_dataset()`, `write_csv_dataset()`, `write_tsv_dataset()` and
#'   `write_delim_dataset()`
#' * **duckplyr:** `compute_parquet()`, `compute_csv()`
#' * **feather:** `write_feather()`
#' * **fst:** `write_fst()`, `write.fst()`
#' * **qs2, qs:** `qs_save()`, `qd_save()`, `qsave()`
#' * **haven:** `write_sav()`, `write_dta()`, `write_sas()`, `write_xpt()`
#' * **foreign:** `write.dta()`, `write.dbf()`, `write.foreign()` (the data file),
#'   `write.arff()`
#' * **readstata13:** `save.dta13()`
#' * **SASxport:** `write.xport()`
#' * **R.matlab, rmatio:** `writeMat()`, `write.mat()`
#' * **xgboost, safetensors:** `xgb.save()`, `safe_save_file()`
#' * **jsonlite:** `write_json()`
#' * **yaml:** `write_yaml()`
#' * **xml2:** `write_xml()`, `write_html()`
#' * **ini, configr:** `write.ini()`, `write.config()`
#' * **stringi:** `stri_write_lines()`
#' * **rio:** `export()`
#' * **ape, seqinr:** `write.tree()`, `write.nexus()`, `write.dna()`,
#'   `write.FASTA()`, `write.fasta()`
#' * **RNifti, tuneR:** `writeNifti()`, `writeWave()`
#' * **Archives:** `zip()` and `tar()` in utils, `zip()` and `zipr()` in zip,
#'   `archive_write_files()` and `archive_write_dir()` in archive
#'
#' Excel and OpenDocument:
#' * **writexl:** `write_xlsx()`
#' * **openxlsx:** `write.xlsx()`, `saveWorkbook()`
#' * **openxlsx2:** `write_xlsx()`, `wb_save()` (but not `wb$save()`)
#' * **xlsx:** `write.xlsx()`, `write.xlsx2()`, `saveWorkbook()`
#' * **XLConnect:** `saveWorkbook()`, `writeWorksheetToFile()`,
#'   `writeNamedRegionToFile()`
#' * **WriteXLS:** `WriteXLS()`
#' * **readODS:** `write_ods()`, `write_fods()`
#'
#' Tables, documents and web pages:
#' * **tinytable:** `save_tt()`
#' * **kableExtra:** `save_kable()`
#' * **gt:** `gtsave()`
#' * **xtable:** `print()` with `file`
#' * **stargazer:** `stargazer()` with `out`
#' * **texreg:** `texreg()`, `htmlreg()`, `wordreg()`, `screenreg()` and
#'   `plotreg()` with `file`
#' * **Hmisc:** `latex()` and `html()` for data frames
#' * **tables, tableHTML:** `toLatex()`, `toHTML()`, `write_tableHTML()`
#' * **memisc:** `write_html()`, `write.mtable()`
#' * **formatters:** `export_as_txt()`, `export_as_rtf()`
#' * **reporter:** `write_report()`
#' * **arsenal:** `write2word()`, `write2html()`, `write2pdf()`
#' * **compareGroups:** `export2word()`, `export2pdf()`
#' * **flextable:** `save_as_docx()`, `save_as_html()`, `save_as_pptx()`,
#'   `save_as_image()`, `save_as_rtf()`
#' * **officer:** `print()` with `target`
#' * **huxtable:** `quick_docx()`, `quick_xlsx()`, `quick_html()`, `quick_pdf()`,
#'   `quick_pptx()`, `quick_latex()`, `quick_rtf()`
#' * **htmlwidgets, htmltools:** `saveWidget()`, `save_html()`
#' * **visNetwork, networkD3:** `visSave()`, `saveNetwork()`
#' * **webshot, webshot2:** `webshot()`
#' * **pagedown:** `chrome_print()` with `output`
#' * **qpdf, pdftools:** `pdf_combine()`, `pdf_subset()`, `pdf_compress()`,
#'   `pdf_rotate_pages()`, `pdf_overlay_stamp()`, `pdf_convert()` with `filenames`
#' * **knitr, bibtex:** `write_bib()`, `write.bib()`
#' * **plotly:** `save_image()`
#'
#' Maps, grids and networks:
#' * **sf:** `st_write()`, `write_sf()`
#' * **terra:** `writeRaster()`, `writeVector()`, `writeCDF()`
#' * **raster:** `writeRaster()`
#' * **stars:** `write_stars()`
#' * **tmap:** `tmap_save()`
#' * **mapsf:** `mf_png()`, `mf_svg()`
#' * **sp:** `write.asciigrid()`
#' * **geojsonio:** `geojson_write()`, `topojson_write()`
#' * **ncdf4, RNetCDF:** `nc_create()`, `create.nc()`
#' * **igraph:** `write_graph()`
#'
#' This also works when another package calls one of these functions for you. That
#' covers, for example, `sjPlot::tab_model()`, `fixest::etable()`,
#' `pheatmap::pheatmap()`, `VennDiagram::venn.diagram()`, `r2rtf::write_rtf()`,
#' `expss::write_labelled_xlsx()` and `datawizard::data_write()`. A
#' file that is saved under a temporary name and then renamed is listed under the
#' temporary name. Use `ignore` to leave out the temporary name, and
#' [tinytrail_write()] to record the final one.
#'
#' If you save with another function, add it with `extra_hooks` or wrap the
#' file path in [tinytrail_write()]. Also use [tinytrail_write()] when you save
#' through a connection such as `gzfile()`, because only file paths given as
#' text are recorded automatically.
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
#' @returns `name` (the script name), invisibly. Called for its side effect of
#'   creating or updating the YAML trail file in the project root.
#' @seealso [tinytrail_write()] for files that are not recorded automatically,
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
  options(.tinytrail_registry_path = registry_path)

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

  options(.tinytrail_current_script = name,
          .tinytrail_ignore         = .ignore_patterns(ignore))

  .runtime_starts[[name]] <- Sys.time()

  if (auto) {
    .setup_write_hooks(extra = extra_hooks)
    source_idx <- .source_frame_idx()
    if (length(source_idx) > 0L) {
      teardown_ <- .teardown_write_hooks
      do.call(
        on.exit,
        list(bquote((.(teardown_))()), add = TRUE, after = TRUE),
        envir = sys.frame(source_idx[length(source_idx)])
      )
    }
    # Rscript / interactive: hooks stay active until R exits — no teardown needed
  }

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
#' * the save function is not in the list in [tinytrail()], for example
#'   `cat()`;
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
    rel_file <- if (startsWith(file, root)) substring(file, nchar(root) + 2L) else file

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
#' @param sample_values Logical. Record 5 sample values per column. Default `TRUE`.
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
