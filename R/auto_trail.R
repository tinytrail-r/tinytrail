# Private helpers for automatic write-call interception (used by tinytrail()).

# Built-in write functions to intercept, by package: c(function = argument that
# holds the output file path). The argument can also be an R expression that
# gives the path, evaluated inside the function. Keep the list in
# ?recorded_functions (R/recorded_functions.R) in sync.
# Left out on purpose:
# - cat(), writeBin() and functions that only write to a connection: cat() is
#   called constantly by other packages and by .write_registry() itself.
# - Functions whose argument is only sometimes a file, where a keyword would be
#   recorded as a file, e.g. modelsummary(output = "markdown"). The files they
#   do save are recorded through the package that writes them.
.WRITE_HOOKS <- list(
  base         = c(saveRDS = "file", save = "file", write = "file",
                   writeLines = "con", dput = "file", dump = "file",
                   sink = "file"),
  utils        = c(write.table = "file", write.csv = "file", write.csv2 = "file",
                   zip = "zipfile", tar = "tarfile"),
  # Graphics devices: the path is set when the device opens
  grDevices    = c(png = "filename", jpeg = "filename", tiff = "filename",
                   bmp = "filename", pdf = "file", cairo_pdf = "filename",
                   svg = "filename", postscript = "file", cairo_ps = "filename",
                   bitmap = "file"),
  Cairo        = c(Cairo = "file", CairoPNG = "filename",
                   CairoJPEG = "filename", CairoTIFF = "filename",
                   CairoPDF = "file", CairoSVG = "file", CairoPS = "file"),
  tikzDevice   = c(tikz = "file"),
  devEMF       = c(emf = "file"),
  ggiraph      = c(dsvg = "file"),
  ragg         = c(agg_png = "filename", agg_jpeg = "filename",
                   agg_tiff = "filename", agg_webp = "filename",
                   agg_ppm = "filename"),
  svglite      = c(svglite = "filename"),
  # Plots and images
  ggplot2      = c(ggsave = "filename"),
  cowplot      = c(save_plot = "filename", ggsave2 = "filename"),
  gganimate    = c(anim_save = "filename"),
  animation    = c(saveGIF = "movie.name", saveVideo = "video.name",
                   saveHTML = "htmlfile"),
  av           = c(av_encode_video = "output", av_capture_graphics = "output"),
  gifski       = c(gifski = "gif_file", save_gif = "gif_file"),
  magick       = c(image_write = "path", image_write_gif = "path",
                   image_write_video = "path"),
  rsvg         = c(rsvg_png = "file", rsvg_webp = "file", rsvg_pdf = "file",
                   rsvg_svg = "file", rsvg_ps = "file", rsvg_eps = "file"),
  DiagrammeR   = c(export_graph = "file_name"),
  rgl          = c(writeOBJ = "con", writeSTL = "con", writePLY = "con",
                   rgl.postscript = "filename"),
  webp         = c(write_webp = "target"),
  ijtiff       = c(write_tif = "path"),
  pixmap       = c(write.pnm = "file"),
  png          = c(writePNG = "target"),
  jpeg         = c(writeJPEG = "target"),
  tiff         = c(writeTIFF = "where"),
  # Data
  readr        = c(write_csv = "file", write_csv2 = "file", write_tsv = "file",
                   write_delim = "file", write_excel_csv = "file",
                   write_excel_csv2 = "file", write_rds = "file",
                   write_lines = "file", write_file = "file"),
  vroom        = c(vroom_write = "file", vroom_write_lines = "file"),
  data.table   = c(fwrite = "file"),
  nanoparquet  = c(write_parquet = "file", append_parquet = "file"),
  arrow        = c(write_parquet = "sink", write_feather = "sink",
                   write_ipc_file = "sink", write_ipc_stream = "sink",
                   write_csv_arrow = "sink", write_dataset = "path",
                   write_csv_dataset = "path", write_tsv_dataset = "path",
                   write_delim_dataset = "path"),
  duckplyr     = c(compute_parquet = "path", compute_csv = "path"),
  feather      = c(write_feather = "path"),
  fst          = c(write_fst = "path", write.fst = "path"),
  qs2          = c(qs_save = "file", qd_save = "file"),
  qs           = c(qsave = "file"),
  haven        = c(write_sav = "path", write_dta = "path", write_sas = "path",
                   write_xpt = "path"),
  foreign      = c(write.dta = "file", write.dbf = "file",
                   write.foreign = "datafile", write.arff = "file"),
  readstata13  = c(save.dta13 = "file"),
  SASxport     = c(write.xport = "file"),
  R.matlab     = c(writeMat.default = "con"),
  rmatio       = c(write.mat = "filename"),
  xgboost      = c(xgb.save = "fname"),
  safetensors  = c(safe_save_file = "path"),
  jsonlite     = c(write_json = "path"),
  yaml         = c(write_yaml = "file"),
  xml2         = c(write_xml = "file", write_html = "file"),
  ini          = c(write.ini = "filepath"),
  configr      = c(write.config = "file.path"),
  stringi      = c(stri_write_lines = "con"),
  rio          = c(export = "file"),
  ape          = c(write.tree = "file", write.nexus = "file", write.dna = "file",
                   write.FASTA = "file"),
  seqinr       = c(write.fasta = "file.out"),
  RNifti       = c(writeNifti = "file"),
  tuneR        = c(writeWave = "filename"),
  # Excel and OpenDocument
  writexl      = c(write_xlsx = "path"),
  openxlsx     = c(saveWorkbook = "file", write.xlsx = "file"),
  openxlsx2    = c(write_xlsx = "file", wb_save = "file"),
  xlsx         = c(write.xlsx = "file", write.xlsx2 = "file",
                   saveWorkbook = "file"),
  # also covers writeWorksheetToFile() and writeNamedRegionToFile()
  XLConnect    = c(saveWorkbook = "if (missing(file)) object@filename else file"),
  WriteXLS     = c(WriteXLS = "ExcelFileName"),
  readODS      = c(write_ods = "path", write_fods = "path"),
  # Tables and documents
  tinytable    = c(save_tt = "output"),
  kableExtra   = c(save_kable = "file"),
  gt           = c(gtsave = "filename"),
  xtable       = c(print.xtable = "file"),
  stargazer    = c(stargazer = "out"),
  texreg       = c(wordreg = "file"),   # the others use write()
  Hmisc        = c(latex.default = "file", html.data.frame = "file"),
  tables       = c(toHTML = "file", toLatex.tabular = "file"),
  tableHTML    = c(write_tableHTML = "file"),
  memisc       = c(write_html = "file", write.mtable = "file"),
  formatters   = c(export_as_txt = "file", export_as_rtf = "file"),
  reporter     = c(write_report = "if (is.null(file_path)) x$file_path else file_path"),
  arsenal      = c(write2word = "file", write2html = "file", write2pdf = "file"),
  compareGroups = c(export2word = "file", export2pdf = "file"),
  flextable    = c(save_as_docx = "path", save_as_html = "path",
                   save_as_pptx = "path", save_as_image = "path",
                   save_as_rtf = "path"),
  officer      = c(print.rdocx = "target", print.rpptx = "target",
                   print.rxlsx = "target", print.rtf = "target"),
  huxtable     = c(quick_docx = "file", quick_xlsx = "file",
                   quick_html = "file", quick_pdf = "file",
                   quick_pptx = "file", quick_latex = "file",
                   quick_rtf = "file"),
  qpdf         = c(pdf_combine = "output", pdf_subset = "output",
                   pdf_compress = "output", pdf_rotate_pages = "output",
                   pdf_overlay_stamp = "output"),
  pdftools     = c(pdf_convert = "filenames"),
  # write_bib(...) passes its arguments on to xfun::pkg_bib(x, file, ...); in
  # older knitr it has a `file` argument of its own
  knitr        = c(write_bib = paste0("if (exists('file', inherits = FALSE)) file else ",
                                      "(function(x, file = '', ...) file)(...)")),
  bibtex       = c(write.bib = "file"),
  zip          = c(zip = "zipfile", zipr = "zipfile"),
  archive      = c(archive_write_files = "archive", archive_write_dir = "archive"),
  # Web pages and widgets
  htmlwidgets  = c(saveWidget = "file"),
  htmltools    = c(save_html = "file"),
  visNetwork   = c(visSave = "file"),
  networkD3    = c(saveNetwork = "file"),
  webshot      = c(webshot = "file"),
  webshot2     = c(webshot = "file"),
  # The default uses `format` before the function has picked one
  pagedown     = c(chrome_print = "if (!missing(output)) output"),
  plotly       = c(save_image = "file"),
  # Maps and grids
  sf           = c(st_write = "dsn"),   # also covers write_sf()
  # terra's writeRaster() also covers raster's
  terra        = c(writeRaster = "filename", writeVector = "filename",
                   writeCDF = "filename"),
  stars        = c(write_stars = "dsn"),
  tmap         = c(tmap_save = "filename"),
  mapsf        = c(mf_png = "filename", mf_svg = "filename"),
  sp           = c(write.asciigrid = "fname"),
  geojsonio    = c(geojson_write = "file", topojson_write = "file"),
  ncdf4        = c(nc_create = "filename"),
  RNetCDF      = c(create.nc = "filename"),
  igraph       = c(write_graph = "file")
)

# Parses "pkg::fn" or "fn" from an extra_hooks entry into a spec list.
.parse_hook_spec <- function(entry_name, arg) {
  if (grepl("::", entry_name, fixed = TRUE)) {
    parts <- strsplit(entry_name, "::", fixed = TRUE)[[1L]]
    list(fn = parts[2L], pkg = parts[1L], arg = arg)
  } else {
    list(fn = entry_name, pkg = NULL, arg = arg)
  }
}

# Returns the environment to trace `fn` in, or NULL while its package is not
# loaded. Prefers the attached package env, where trace() covers both fn() and
# pkg::fn() calls. Falls back to the namespace for packages that are loaded but
# not attached and for unexported S3 methods such as officer's print methods.
.trace_env <- function(pkg, fn) {
  if (is.null(pkg)) return(globalenv())
  if (!isNamespaceLoaded(pkg)) return(NULL)
  pkg_env_name <- paste0("package:", pkg)
  if (pkg_env_name %in% search() &&
      exists(fn, envir = as.environment(pkg_env_name), inherits = FALSE))
    as.environment(pkg_env_name)
  else
    asNamespace(pkg)
}

# Packages whose own file writes are never outputs of the user's script:
# knitr/rmarkdown/Quarto chunk figures, cache files and temporary files.
.TOOLING_NAMESPACES <- c("knitr", "rmarkdown", "evaluate", "quarto")

# TRUE when a hooked write function was called directly by tooling rather than
# by the user's code. tinytrail records only what the user's code saves to disk
# (issue #9). Tooling means:
# - RStudio, which keeps its internal R functions (`.rs.*`) in the attached
#   "tools:rstudio" environment and uses them to save the Plots pane (a
#   <hash>.png per plot and a <uuid>.snapshot via save());
# - functions from .TOOLING_NAMESPACES, e.g. knitr opening png() for chunk
#   figures or save() for its cache.
# `fn_env` is the evaluation frame of the traced write function (the tracer
# passes `environment()`). Starting from the frame that called it, the call
# chain is walked upwards until a frame belongs either to the user (code whose
# environment leads to the global env, or top level) or to tooling. Frames of
# other packages in between (lapply(), purrr, tools::makeLazyLoadDB(), ...) are
# passed through, so `lapply(x, saveRDS, ...)` in a script is still recorded
# while knitr's cache files are not. Code that merely runs under the IDE, or
# that knitr/source() evaluates with eval() (chunk code), counts as user code. Explicit tinytrail_write() calls
# are never affected.
.called_by_tooling <- function(fn_env) {
  frames  <- sys.frames()
  parents <- sys.parents()
  # The first match is the write function's own frame; later matches are the
  # eval() frames that trace() uses to run the tracer inside it.
  idx <- which(vapply(frames, identical, logical(1), fn_env))
  if (length(idx) == 0L) return(FALSE)
  ide_env <- if ("tools:rstudio" %in% search()) as.environment("tools:rstudio")

  owner <- function(env) {
    while (is.environment(env) &&
           !identical(env, globalenv()) && !identical(env, emptyenv())) {
      if (!is.null(ide_env) && identical(env, ide_env)) return("tooling")
      if (isNamespace(env))
        return(if (getNamespaceName(env) %in% .TOOLING_NAMESPACES) "tooling" else "package")
      env <- parent.env(env)
    }
    "user"
  }

  k <- parents[idx[1L]]
  seen <- integer(0)
  while (k >= 1L && !(k %in% seen)) {
    seen <- c(seen, k)
    # Code run through eval() is code someone asked to run: a knitted chunk,
    # a sourced line, a callr/targets step. Treat it as the user's code even
    # when its environment's parent is a package namespace.
    if (identical(sys.function(k), base::eval)) return(FALSE)
    who <- owner(frames[[k]])
    if (who != "package") return(who == "tooling")
    k <- parents[k]
  }
  FALSE  # reached top level: user code
}

# Where packages keep their own data and caches on Linux, Mac and Windows.
.package_folders <- function() {
  folders <- c(
    "~/.cache", "~/.local/share", "~/Library/Caches",
    "~/Library/Application Support",
    Sys.getenv(c("XDG_CACHE_HOME", "XDG_DATA_HOME", "LOCALAPPDATA", "APPDATA"))
  )
  folders[nzchar(folders)]
}

# TRUE when `path` is not a lasting output: inside tempdir() or one of the
# folders where packages keep their own data and caches (.package_folders()), but
# outside the project (the folder holding _tinytrail.yaml). Temporary
# files are deleted when R exits, and the rest belongs to packages: ggiraph and rvg,
# for example, save font files there. RStudio
# writes inline plot previews there (<hash>.png in Rtmp...) by calling png()
# straight from its C++ side, which looks like a top-level call, so the caller
# check in .called_by_tooling() cannot catch it (issue #9). A project that
# itself lives in tempdir() (tests, reprexes) still has its files recorded.
.is_scratch_file <- function(path) {
  norm <- function(p) {
    p <- normalizePath(p, winslash = "/", mustWork = FALSE)
    if (.Platform$OS.type == "windows") tolower(p) else p
  }
  inside <- function(dir, root) identical(dir, root) || startsWith(dir, paste0(root, "/"))
  dir <- dirname(path)
  if (!grepl("^(/|~|[A-Za-z]:|\\\\)", dir)) dir <- file.path(getwd(), dir)
  dir <- norm(dir)
  scratch <- vapply(c(tempdir(), .package_folders()), norm, character(1L))
  if (!any(vapply(scratch, \(root) inside(dir, root), logical(1L)))) return(FALSE)
  registry <- getOption(".tinytrail_registry_path")
  project  <- if (is.character(registry)) norm(dirname(registry)) else NULL
  is.null(project) || !inside(dir, project)
}

# The file paths in `x`, or nothing when it is not text. Left out:
# - database strings such as "PG:dbname=x password=y", which sf::st_write()
#   accepts in place of a file. They can hold a password, so they must never
#   end up in the trail;
# - the default name of a graphics device (Rplot%03d.svg). ggsave("a.svg") opens
#   svglite() in a way that shows this default instead of the real name;
# - commands to send the output to ("|gs ..."), used by bitmap().
.file_paths <- function(x) {
  if (!is.character(x)) return(character(0))
  x <- x[!is.na(x) & nzchar(x)]
  x[!grepl("^(PG|PGEO|MYSQL|MSSQL|OCI|ODBC|HANA|MONGODB|MONGODBV3):", x,
           ignore.case = TRUE) &
      !grepl("://[^/]*@", x) &
      !grepl("^Rplot%03d\\.", x) &
      !startsWith(x, "|")]
}

# Turns tinytrail(ignore = ) into a list of `text`, matched as plain text, and
# `regex`, patterns for grepl(perl = TRUE). stringr's regex() marks a pattern
# with a class and keeps its settings in an attribute, so stringr itself isn't
# needed here. c() drops that class, so a mix has to come as a list. An invalid
# pattern is dropped with a warning, so that it can't get in the way later.
.ignore_patterns <- function(ignore) {
  out <- list(text = character(0), regex = character(0))
  for (x in if (is.list(ignore)) ignore else list(ignore)) {
    strings <- enc2utf8(as.character(x))
    strings <- strings[!is.na(strings) & nzchar(strings)]
    if (!inherits(x, "stringr_regex")) {
      out$text <- c(out$text, strings)
      next
    }
    set   <- attr(x, "options")
    flags <- c(i = "case_insensitive", m = "multiline", x = "comments", s = "dotall")
    flags <- names(flags)[vapply(flags, \(f) isTRUE(set[[f]]), logical(1L))]
    # (*UCP): \w and \d also match letters such as \u00e5, as they do in stringr
    prefix <- paste0("(*UCP)", if (length(flags)) paste0("(?", paste(flags, collapse = ""), ")"))
    for (string in strings) {
      pattern <- paste0(prefix, string)
      valid <- tryCatch({
        suppressWarnings(grepl(pattern, "", perl = TRUE))
        TRUE
      }, error = function(e) FALSE)
      if (valid) {
        out$regex <- c(out$regex, pattern)
      } else {
        warning("tinytrail(): `ignore` has an invalid regular expression, which is skipped: ",
                string, call. = FALSE)
      }
    }
  }
  out
}

# TRUE when the file name matches one of the entries in tinytrail(ignore = ).
.is_ignored <- function(path) {
  ignore <- getOption(".tinytrail_ignore")
  name   <- enc2utf8(basename(path))
  any(vapply(ignore$text, grepl, logical(1L), x = name, fixed = TRUE),
      vapply(ignore$regex, grepl, logical(1L), x = name, perl = TRUE))
}

# Records the files that a traced function is about to save. `fn_env` is the
# evaluation frame of that function.
.record_files <- function(x, fn_env) {
  files <- .file_paths(x)
  # Checked first: writeLines() is also called very often with a connection
  if (length(files) == 0L || .called_by_tooling(fn_env)) return(invisible(NULL))
  for (file in files)
    if (!.is_scratch_file(file) && !.is_ignored(file)) tinytrail_write(file)
}

# Traces a single function. Returns TRUE on success, FALSE if unavailable.
.hook_one <- function(fn_name, pkg, arg) {
  where <- .trace_env(pkg, fn_name)
  # An older or newer version of a package may not have the function
  if (is.null(where) || !exists(fn_name, envir = where, inherits = is.null(pkg)))
    return(FALSE)

  # ggsave() and gtsave() take the folder in a separate `path` argument
  file_ <- if (grepl("(", arg, fixed = TRUE)) str2lang(arg) else as.name(arg)
  if (arg == "filename" &&
      "path" %in% names(formals(get(fn_name, envir = where))))
    file_ <- quote(if (is.null(path)) filename else file.path(path, filename))

  # Runs inside the traced function, so it must not create variables there
  tracer <- bquote(
    tryCatch(
      if (!is.null(getOption(".tinytrail_current_script")))
        .(.record_files)(.(file_), environment()),
      error = function(e) NULL
    )
  )

  tryCatch(
    { suppressMessages(trace(fn_name, tracer = tracer, print = FALSE, where = where)); TRUE },
    error = function(e) FALSE
  )
}

# Makes `recording` the one in force: which script the saved files belong to, and
# whether they are recorded automatically. Hooks from an earlier tinytrail() call
# are always removed first, so `auto = FALSE` really turns them off.
.start_recording <- function(recording) {
  .teardown_write_hooks()
  options(.tinytrail_recording      = recording,
          .tinytrail_current_script = recording$script,
          .tinytrail_registry_path  = recording$registry_path,
          .tinytrail_ignore         = recording$ignore)
  if (recording$auto) .setup_write_hooks(extra = recording$extra_hooks)
}

# Runs when a source()d script or rendered report that called tinytrail()
# ends. `caller` is the recording that was in force before it, e.g. that of a
# main.R; NULL if none.
.resume_recording <- function(caller) {
  if (!is.null(caller)) return(.start_recording(caller))
  .teardown_write_hooks()
  options(.tinytrail_recording = NULL)
}

# Activates hooks for all built-in write functions plus any user-supplied extras.
# Packages that are not loaded yet are hooked when they load, so tinytrail()
# never loads a package itself: loading every package in .WRITE_HOOKS would
# take several seconds, and xlsx would start Java.
# Stores the active hooks in an option for teardown.
.setup_write_hooks <- function(extra = NULL) {
  hooks <- .WRITE_HOOKS
  specs <- lapply(seq_along(extra$fn), \(i) .parse_hook_spec(extra$fn[i], extra$arg[i]))
  for (spec in specs) {
    if (is.null(spec$pkg)) next
    hooks[[spec$pkg]] <- c(
      hooks[[spec$pkg]][setdiff(names(hooks[[spec$pkg]]), spec$fn)],
      structure(spec$arg, names = spec$fn)
    )
  }

  options(.tinytrail_traced_fns = NULL)
  for (spec in specs) {
    if (is.null(spec$pkg)) .hook_and_note(spec$fn, NULL, spec$arg)
  }

  .remove_load_hooks()
  for (pkg in names(hooks)) {
    if (isNamespaceLoaded(pkg)) {
      .hook_package(pkg, hooks[[pkg]])
    } else {
      setHook(packageEvent(pkg, "onLoad"), .load_hook(pkg, hooks[[pkg]]))
    }
  }
  options(.tinytrail_waiting_pkgs = names(hooks))
  invisible(NULL)
}

.hook_package <- function(pkg, fns) {
  for (fn in names(fns)) .hook_and_note(fn, pkg, fns[[fn]])
}

.hook_and_note <- function(fn, pkg, arg) {
  if (.hook_one(fn, pkg, arg)) {
    options(.tinytrail_traced_fns = c(getOption(".tinytrail_traced_fns"),
                                      list(list(fn = fn, pkg = pkg))))
  }
}

# The function R runs when `pkg` loads. The class marks it as tinytrail's own,
# so that .remove_load_hooks() leaves everyone else's hooks alone.
.load_hook <- function(pkg, fns) {
  force(pkg)
  force(fns)
  structure(function(...) .hook_package(pkg, fns), class = "tinytrail_load_hook")
}

.remove_load_hooks <- function() {
  for (pkg in getOption(".tinytrail_waiting_pkgs")) {
    event <- packageEvent(pkg, "onLoad")
    setHook(event, Filter(\(h) !inherits(h, "tinytrail_load_hook"), getHook(event)),
            "replace")
  }
  options(.tinytrail_waiting_pkgs = NULL)
}

# Removes all active hooks and clears the tracking options.
.teardown_write_hooks <- function() {
  .remove_load_hooks()
  for (spec in getOption(".tinytrail_traced_fns")) {
    where <- .trace_env(spec$pkg, spec$fn)
    if (!is.null(where))
      tryCatch(suppressMessages(untrace(spec$fn, where = where)), error = function(e) NULL)
  }
  options(.tinytrail_traced_fns = NULL)
  invisible(NULL)
}
