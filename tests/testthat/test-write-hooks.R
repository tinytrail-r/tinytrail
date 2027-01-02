# Tests for auto-hook interception.
# Each test verifies that calling a hooked write function records the output
# path in the registry. We test the hook fires — not that the write function
# itself works correctly (that is the upstream package's responsibility).

# ---------------------------------------------------------------------------
# File-local helpers
# ---------------------------------------------------------------------------

local_session <- function(tmp, envir = parent.frame()) {
  withr::local_dir(tmp, .local_envir = envir)
  withr::local_options(
    .tinytrail_current_script = NULL,
    .tinytrail_registry_path  = NULL,
    .tinytrail_traced_fns     = NULL,
    .tinytrail_recording      = NULL,
    .local_envir = envir
  )
  tinytrail(name = "test.R", data_source = "none",
            description = "test")
  # Tear down traces before options are restored (LIFO: this runs first).
  withr::defer(.teardown_write_hooks(), envir = envir)
}

has_output <- function(filename) {
  reg <- read_trail()
  any(grepl(filename, unlist(reg$scripts[["test.R"]]$outputs), fixed = TRUE))
}

# ---------------------------------------------------------------------------
# base R / utils
# ---------------------------------------------------------------------------

test_that("write.csv hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  write.csv(mtcars, "out.csv")
  expect_true(has_output("out.csv"))
})

test_that("write.csv2 hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  write.csv2(mtcars, "out.csv")
  expect_true(has_output("out.csv"))
})

test_that("write.table hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  write.table(mtcars, "out.txt")
  expect_true(has_output("out.txt"))
})

test_that("saveRDS hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  saveRDS(mtcars, "out.rds")
  expect_true(has_output("out.rds"))
})

test_that("save hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  save(mtcars, file = "out.rda")
  expect_true(has_output("out.rda"))
})

# ---------------------------------------------------------------------------
# grDevices — path captured at device open, not dev.off()
# ---------------------------------------------------------------------------

test_that("png hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  png("out.png")
  withr::defer(dev.off())
  expect_true(has_output("out.png"))
})

test_that("jpeg hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  jpeg("out.jpg")
  withr::defer(dev.off())
  expect_true(has_output("out.jpg"))
})

test_that("tiff hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  tiff("out.tif")
  withr::defer(dev.off())
  expect_true(has_output("out.tif"))
})

test_that("bmp hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  bmp("out.bmp")
  withr::defer(dev.off())
  expect_true(has_output("out.bmp"))
})

test_that("pdf hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  pdf("out.pdf")
  withr::defer(dev.off())
  expect_true(has_output("out.pdf"))
})

test_that("postscript hook captures path", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  postscript("out.ps")
  withr::defer(dev.off())
  expect_true(has_output("out.ps"))
})

test_that("cairo_pdf hook captures path", {
  skip_if_not(capabilities("cairo"), "Cairo not available on this platform")
  skip_if_not(
    tryCatch({ f <- tempfile(fileext = ".pdf"); cairo_pdf(f); dev.off(); TRUE },
             error = function(e) FALSE, warning = function(w) FALSE),
    "Cairo DLL failed to load at runtime"
  )
  tmp <- withr::local_tempdir()
  local_session(tmp)
  cairo_pdf("out.pdf")
  withr::defer(dev.off())
  expect_true(has_output("out.pdf"))
})

test_that("svg hook captures path", {
  skip_if_not(capabilities("cairo"), "Cairo not available on this platform")
  skip_if_not(
    tryCatch({ f <- tempfile(fileext = ".svg"); svg(f); dev.off(); TRUE },
             error = function(e) FALSE, warning = function(w) FALSE),
    "Cairo DLL failed to load at runtime"
  )
  tmp <- withr::local_tempdir()
  local_session(tmp)
  svg("out.svg")
  withr::defer(dev.off())
  expect_true(has_output("out.svg"))
})

# ---------------------------------------------------------------------------
# readr
# ---------------------------------------------------------------------------

test_that("write_csv hook captures path", {
  skip_if_not_installed("readr")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  readr::write_csv(mtcars, "out.csv")
  expect_true(has_output("out.csv"))
})

test_that("write_tsv hook captures path", {
  skip_if_not_installed("readr")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  readr::write_tsv(mtcars, "out.tsv")
  expect_true(has_output("out.tsv"))
})

test_that("write_delim hook captures path", {
  skip_if_not_installed("readr")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  readr::write_delim(mtcars, "out.txt", delim = "|")
  expect_true(has_output("out.txt"))
})

test_that("write_rds hook captures path", {
  skip_if_not_installed("readr")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  readr::write_rds(mtcars, "out.rds")
  expect_true(has_output("out.rds"))
})

# ---------------------------------------------------------------------------
# ggplot2
# ---------------------------------------------------------------------------

test_that("ggsave hook captures path", {
  skip_if_not_installed("ggplot2")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg, wt)) + ggplot2::geom_point()
  ggplot2::ggsave("out.png", p, width = 2, height = 2)
  expect_true(has_output("out.png"))
})

# ---------------------------------------------------------------------------
# writexl / openxlsx / openxlsx2
# ---------------------------------------------------------------------------

test_that("write_xlsx hook captures path", {
  skip_if_not_installed("writexl")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  writexl::write_xlsx(mtcars, "out.xlsx")
  expect_true(has_output("out.xlsx"))
})

test_that("saveWorkbook hook captures path", {
  skip_if_not_installed("openxlsx")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "Sheet1")
  openxlsx::saveWorkbook(wb, "out.xlsx", overwrite = TRUE)
  expect_true(has_output("out.xlsx"))
})

# ---------------------------------------------------------------------------
# arrow
# ---------------------------------------------------------------------------

test_that("write_parquet hook captures path", {
  skip_if_not_installed("arrow")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  arrow::write_parquet(mtcars, "out.parquet")
  expect_true(has_output("out.parquet"))
})

test_that("write_feather hook captures path", {
  skip_if_not_installed("arrow")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  arrow::write_feather(mtcars, "out.feather")
  expect_true(has_output("out.feather"))
})

# ---------------------------------------------------------------------------
# haven
# ---------------------------------------------------------------------------

test_that("write_sav hook captures path", {
  skip_if_not_installed("haven")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  haven::write_sav(mtcars, "out.sav")
  expect_true(has_output("out.sav"))
})

test_that("write_dta hook captures path", {
  skip_if_not_installed("haven")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  haven::write_dta(mtcars, "out.dta")
  expect_true(has_output("out.dta"))
})

test_that("write_sas hook captures path", {
  skip_if_not_installed("haven")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  haven::write_sas(mtcars, "out.sas7bdat")
  expect_true(has_output("out.sas7bdat"))
})

# ---------------------------------------------------------------------------
# jsonlite
# ---------------------------------------------------------------------------

test_that("write_json hook captures path", {
  skip_if_not_installed("jsonlite")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  jsonlite::write_json(mtcars, "out.json")
  expect_true(has_output("out.json"))
})

# ---------------------------------------------------------------------------
# data.table
# ---------------------------------------------------------------------------

test_that("fwrite hook captures path", {
  skip_if_not_installed("data.table")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  data.table::fwrite(data.table::as.data.table(mtcars), "out.csv")
  expect_true(has_output("out.csv"))
})

# ---------------------------------------------------------------------------
# tinytable
# ---------------------------------------------------------------------------

test_that("save_tt hook captures path", {
  skip_if_not_installed("tinytable")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  tinytable::save_tt(tinytable::tt(mtcars[1:3, 1:3]), "out.html", overwrite = TRUE)
  expect_true(has_output("out.html"))
})

# ---------------------------------------------------------------------------
# yaml
# ---------------------------------------------------------------------------

test_that("write_yaml hook captures path", {
  skip_if_not_installed("yaml")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  yaml::write_yaml(list(a = 1, b = 2), "out.yaml")
  expect_true(has_output("out.yaml"))
})

# ---------------------------------------------------------------------------
# kableExtra
# ---------------------------------------------------------------------------

test_that("save_kable hook captures path", {
  skip_if_not_installed("kableExtra")
  skip_if_not(rmarkdown::pandoc_available(), "pandoc not available")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  kableExtra::save_kable(kableExtra::kbl(mtcars[1:3, 1:3]), "out.html")
  expect_true(has_output("out.html"))
})

# ---------------------------------------------------------------------------
# Resilience — hook / write failures must not interrupt the user's script
# ---------------------------------------------------------------------------

test_that("tinytrail_write() emits a message but does not error on registry failure", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  writeLines(": invalid ][", "_tinytrail.yaml")   # corrupt the registry
  expect_no_error(tinytrail_write("some/file.csv"))
  expect_message(tinytrail_write("some/file.csv"), "tinytrail")
})

test_that("auto hook does not interrupt the user's write call on registry failure", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  writeLines(": invalid ][", "_tinytrail.yaml")   # corrupt the registry
  expect_no_error(write.csv(mtcars, "out.csv"))
  expect_true(file.exists("out.csv"))             # the write still completed
})

# ---------------------------------------------------------------------------
# IDE-internal writes (issue #9)
# ---------------------------------------------------------------------------

# Simulates RStudio: internal `.rs.*` functions live in an attached
# "tools:rstudio" environment and save the Plots pane (<hash>.png, and a
# <uuid>.snapshot via save()). They are called by closure object, which puts a
# multiline call on the stack.
local_fake_ide <- function(envir = parent.frame()) {
  ide <- attach(NULL, name = "tools:rstudio", warn.conflicts = FALSE)
  withr::defer(detach("tools:rstudio", character.only = TRUE), envir = envir)
  evalq({
    .rs.savePlotPng <- function(filename) {
      grDevices::png(filename)
      plot(1)
      grDevices::dev.off()
      invisible(filename)
    }
    .rs.saveSnapshot <- function(filename) {
      plot <- 1
      save(plot, file = filename)
      invisible(filename)
    }
  }, ide)
  ide
}

test_that("plot files saved by IDE internals are not recorded", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  ide <- local_fake_ide()
  sess <- withr::local_tempdir()

  expect_no_message(
    eval(as.call(list(ide$.rs.savePlotPng, file.path(sess, "fd7225ba.png")))),
    message = "could not record"
  )
  expect_no_message(
    eval(as.call(list(ide$.rs.saveSnapshot, file.path(sess, "77ba5c2f.snapshot")))),
    message = "could not record"
  )
  expect_false(has_output("fd7225ba.png"))
  expect_false(has_output("77ba5c2f.snapshot"))
})

test_that("user writes are still recorded while IDE internals are attached", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  local_fake_ide()

  write.csv(mtcars, "top.csv")
  (function() {
    x <- 1
    saveRDS(x, "nested.rds")
  })()
  expect_true(has_output("top.csv"))
  expect_true(has_output("nested.rds"))
})

test_that("files written by knitr itself are not recorded, chunk writes are", {
  skip_if_not_installed("knitr")
  tmp <- withr::local_tempdir()
  writeLines(c(
    "```{r plot}",
    "plot(1:10)",
    "```",
    "```{r cached, cache=TRUE}",
    "plot(2)",
    "```",
    "```{r save}",
    "write.csv(mtcars, 'chunk.csv')",
    "png('chunk_plot.png'); plot(1); invisible(dev.off())",
    "```"
  ), file.path(tmp, "report.Rmd"))
  local_session(tmp)
  suppressMessages(knitr::knit("report.Rmd", quiet = TRUE, envir = new.env()))

  outputs <- unlist(read_trail()$scripts[["test.R"]]$outputs)
  expect_true(has_output("chunk.csv"))
  expect_true(has_output("chunk_plot.png"))
  expect_false(any(grepl("figure/", outputs, fixed = TRUE)))  # chunk figures
  expect_false(any(grepl("cache/", outputs, fixed = TRUE)))   # knitr cache
  expect_setequal(basename(outputs), c("chunk.csv", "chunk_plot.png"))
})

test_that("writes through other packages' functionals are still recorded", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  invisible(lapply("lapply.rds", function(f) saveRDS(1, f)))
  invisible(Map(saveRDS, list(1), "map.rds"))
  expect_true(has_output("lapply.rds"))
  expect_true(has_output("map.rds"))
})

test_that("session temp files outside the project are not recorded", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  # The test project itself lives in tempdir(), so use a sibling folder that
  # is in tempdir() but outside the project, like RStudio's inline plot files.
  other <- withr::local_tempdir()
  preview <- file.path(other, "132ab11ca11243498a949fc803a5e26a.png")
  png(preview); plot(1); invisible(dev.off())
  saveRDS(1, file.path(tempdir(), "scratch.rds"))
  withr::defer(unlink(file.path(tempdir(), "scratch.rds")))
  write.csv(mtcars, "kept.csv")

  expect_false(has_output("132ab11ca11243498a949fc803a5e26a.png"))
  expect_false(has_output("scratch.rds"))
  expect_true(has_output("kept.csv"))
})

# ---------------------------------------------------------------------------
# The full list of functions
# ---------------------------------------------------------------------------

test_that("base R text functions are recorded", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  x <- 1
  write("a", "write.txt")
  writeLines("a", "lines.txt")
  dput(x, "dput.txt")
  dump("x", "dump.R")
  sink("sink.txt")
  sink()
  con <- file("connection.txt", "w")
  writeLines("a", con)
  close(con)
  outputs <- unlist(read_trail()$scripts[["test.R"]]$outputs)
  expect_setequal(outputs, c("write.txt", "lines.txt", "dput.txt", "dump.R", "sink.txt"))
})

test_that("a package loaded after tinytrail() is hooked when it loads", {
  skip_if_not_installed("nanoparquet")
  unloadNamespace("nanoparquet")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  expect_false(isNamespaceLoaded("nanoparquet"))

  nanoparquet::write_parquet(mtcars, "out.parquet")
  expect_true(has_output("out.parquet"))

  .teardown_write_hooks()
  expect_false(inherits(nanoparquet::write_parquet, "traceable"))
  expect_length(getHook(packageEvent("arrow", "onLoad")), 0L)
})

test_that("hooks are removed again when the package was attached later", {
  skip_if_not_installed("nanoparquet")
  unloadNamespace("nanoparquet")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  withr::local_package("nanoparquet")
  write_parquet(mtcars, "out.parquet")
  expect_true(has_output("out.parquet"))

  .teardown_write_hooks()
  expect_false(inherits(write_parquet, "traceable"))
  expect_false(inherits(nanoparquet::write_parquet, "traceable"))
})

test_that("teardown leaves other packages' load hooks alone", {
  event <- packageEvent("notapackage", "onLoad")
  setHook(event, function(...) "mine")
  withr::defer(setHook(event, NULL, "replace"))
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  tinytrail("test", name = "test.R",
            extra_hooks = list(fn = "notapackage::save_it", arg = "file"))
  expect_length(getHook(event), 2L)
  .teardown_write_hooks()
  expect_length(getHook(event), 1L)
  expect_identical(getHook(event)[[1L]](), "mine")
})

test_that("extra_hooks adds to a package that is already in the list", {
  skip_if_not_installed("jsonlite")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  tinytrail("test", name = "test.R",
            extra_hooks = list(fn = "utils::write.socket", arg = "string"))
  write.csv(mtcars, "out.csv")
  expect_true(has_output("out.csv"))
  expect_s4_class(utils::write.socket, "functionWithTrace")
})

test_that("ggsave(path = ) is recorded with its folder, once", {
  skip_if_not_installed("ggplot2")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  dir.create("figs")
  ggplot2::ggsave("out.png", ggplot2::ggplot(), path = "figs", width = 2, height = 2)
  outputs <- unlist(read_trail()$scripts[["test.R"]]$outputs)
  expect_identical(outputs, "figs/out.png")
})

test_that("only real file paths are recorded", {
  expect_length(.file_paths("PG:dbname=x password=secret"), 0L)
  expect_length(.file_paths("postgresql://user:secret@host/db"), 0L)
  expect_length(.file_paths("Rplot%03d.svg"), 0L)
  expect_length(.file_paths("|gs -sOutputFile=a.png"), 0L)
  expect_length(.file_paths(NULL), 0L)
  expect_length(.file_paths(""), 0L)
  expect_length(.file_paths(stdout()), 0L)
  files <- c("C:/project/out.gpkg", "s3://bucket/out.parquet", "figs/plot%03d.png")
  expect_identical(.file_paths(files), files)
})

test_that("files in the folders where packages keep their data are not recorded", {
  cache <- withr::local_tempdir()
  withr::local_envvar(XDG_CACHE_HOME = cache)
  tmp <- withr::local_tempdir()
  local_session(tmp)
  writeLines("a", file.path(cache, "font.css"))
  writeLines("a", "kept.css")
  expect_identical(read_trail()$scripts[["test.R"]]$outputs,
                   "kept.css")
})

test_that("the hook leaves the traced function's own variables alone", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  writeLines("a", "in.txt")
  utils::tar("out.tar", files = "in.txt", tar = "internal")
  expect_identical(utils::untar("out.tar", list = TRUE, tar = "internal"), "in.txt")
  expect_true(has_output("out.tar"))
})

test_that("a function that this version of a package lacks is skipped", {
  skip_if_not_installed("jsonlite")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  requireNamespace("jsonlite")
  expect_no_error(
    tinytrail("test", name = "test.R",
              extra_hooks = list(fn = "jsonlite::not_there", arg = "filename"))
  )
  jsonlite::write_json(1, "out.json")
  expect_true(has_output("out.json"))
})

test_that("ignore leaves out files by file name", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  tinytrail("test", name = "test.R", ignore = c("_tmp_", ".part"))
  dir.create("a_tmp_folder")
  write.csv(mtcars, "data_tmp_1.csv")
  saveRDS(1, "model.rds.part")
  saveRDS(1, "modelXpart.rds")              # plain text, not a pattern
  write.csv(mtcars, "a_tmp_folder/b.csv")   # folder names don't count
  saveRDS(1, tinytrail_write("kept_tmp_.rds"))
  outputs <- read_trail()$scripts[["test.R"]]$outputs
  expect_setequal(outputs, c("modelXpart.rds", "a_tmp_folder/b.csv", "kept_tmp_.rds"))

  # Nothing is ignored by default, also after a call that did
  tinytrail("test", name = "test.R")
  write.csv(mtcars, "data_tmp_1.csv")
  expect_true(has_output("data_tmp_1.csv"))
})

test_that("ignore accepts stringr's regex(), alone or in a list with plain text", {
  skip_if_not_installed("stringr")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  save_all <- function() {
    for (f in c("test_12.rds", "my_test_1.rds", "DRAFT.rds", "a_tmp_.rds", "b.rds"))
      saveRDS(1, f)
    read_trail()$scripts[["test.R"]]$outputs
  }

  tinytrail("test", name = "test.R", ignore = stringr::regex("^test_[0-9]+"))
  expect_setequal(save_all(), c("my_test_1.rds", "DRAFT.rds", "a_tmp_.rds", "b.rds"))

  tinytrail("test", name = "test.R", ignore = stringr::regex(c("^test_", "^b[.]")))
  expect_setequal(save_all(), c("my_test_1.rds", "DRAFT.rds", "a_tmp_.rds"))

  tinytrail("test", name = "test.R", ignore = list(
    "_tmp_", "^b",   # plain text, so "^b" matches nothing here
    stringr::regex("^test_\\d+"), stringr::regex("draft", ignore_case = TRUE)
  ))
  expect_setequal(save_all(), c("my_test_1.rds", "b.rds"))
})

test_that("an invalid regex() in ignore warns, and files are still saved and recorded", {
  skip_if_not_installed("stringr")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  expect_warning(
    tinytrail("test", name = "test.R",
              ignore = list(stringr::regex("(oops"), "_tmp_")),
    "invalid regular expression.*\\(oops"
  )
  expect_silent(saveRDS(1, "(oops.rds"))
  saveRDS(1, "a_tmp_.rds")
  expect_true(file.exists("(oops.rds"))
  expect_identical(read_trail()$scripts[["test.R"]]$outputs, "(oops.rds")
})

test_that("regex() in ignore matches letters outside ASCII like stringr does", {
  skip_if_not_installed("stringr")
  skip_if_not(l10n_info()[["UTF-8"]])
  local_session(withr::local_tempdir())
  tinytrail("test", name = "test.R", ignore = stringr::regex("^\\w+[.]rds$"))
  expect_true(.is_ignored("\u00e5r.rds"))
  expect_false(.is_ignored("a b.rds"))
})

test_that("a file saved under an ignored name and renamed can be recorded", {
  skip_if_not_installed("nanoparquet")
  tmp <- withr::local_tempdir()
  local_session(tmp)
  tinytrail("test", name = "test.R", ignore = "_tmp_")
  nanoparquet::write_parquet(mtcars, "a_tmp_.parquet")
  file.rename("a_tmp_.parquet", "a.parquet")
  tinytrail_write("a.parquet")
  expect_identical(read_trail()$scripts[["test.R"]]$outputs,
                   "a.parquet")
})

test_that("the help page ?recorded_functions lists every recorded function", {
  rd <- tryCatch(tools::Rd_db("tinytrail")[["recorded_functions.Rd"]], error = function(e) NULL)
  skip_if(is.null(rd), "installed help page not available")
  text <- paste(unlist(rd), collapse = "")
  fns  <- unlist(lapply(.WRITE_HOOKS, names), use.names = FALSE)
  # S3 methods are listed by the function the user calls
  fns  <- sub("^(print|latex|html|toLatex|writeMat)\\..*$", "\\1", fns)
  listed <- vapply(fns, \(fn) grepl(paste0(fn, "("), text, fixed = TRUE), logical(1L))
  expect_identical(fns[!listed], character(0))
})

# Catches a renamed argument in a package, which would otherwise silently stop
# its files from being recorded. Older package versions may lack a function.
test_that("every function in the list has the listed argument", {
  skip_on_cran()
  withr::local_envvar(RGL_USE_NULL = "TRUE")
  java <- c("xlsx", "XLConnect")   # loading these starts Java
  for (pkg in setdiff(names(.WRITE_HOOKS), java)) {
    if (!suppressWarnings(requireNamespace(pkg, quietly = TRUE))) next
    for (fn in names(.WRITE_HOOKS[[pkg]])) {
      f <- get0(fn, envir = asNamespace(pkg), inherits = FALSE)
      if (is.null(f)) next
      # Functions that only take `...`, such as write.csv(), have no such argument
      if (pkg == "utils" && names(formals(f))[1L] == "...") next
      if (pkg == "knitr") next   # depends on the version, has its own test
      arg <- all.vars(str2lang(.WRITE_HOOKS[[pkg]][[fn]]))
      expect_true(all(arg %in% names(formals(f))),
                  label = paste0(pkg, "::", fn, "(", arg, " = )"))
    }
  }
})

test_that("knitr::write_bib() is recorded in old and new versions of knitr", {
  tmp <- withr::local_tempdir()
  local_session(tmp)
  suppressWarnings(knitr::write_bib("base", "positional.bib"))
  suppressWarnings(knitr::write_bib("base", file = "named.bib"))
  expect_true(has_output("positional.bib"))
  expect_true(has_output("named.bib"))

  # The two forms of its arguments, whichever version is installed
  path <- str2lang(.WRITE_HOOKS$knitr[["write_bib"]])
  old <- eval(call("function", as.pairlist(alist(x = , file = "")), path))
  new <- eval(call("function", as.pairlist(alist(... = )), path))
  for (f in list(old, new)) {
    expect_equal(f("base", "a.bib"), "a.bib")
    expect_equal(f("base", file = "a.bib"), "a.bib")
    expect_equal(f("base"), "")
  }
})

# ---------------------------------------------------------------------------
# Scripts that run other scripts, and turning recording off
# ---------------------------------------------------------------------------

outputs_of <- function(script) read_trail()$scripts[[script]]$outputs

# A session in an empty project, with no script recorded yet
local_empty_session <- function(envir = parent.frame()) {
  tmp <- withr::local_tempdir(.local_envir = envir)
  local_session(tmp, envir = envir)
  .teardown_write_hooks()
  options(.tinytrail_recording = NULL, .tinytrail_current_script = NULL)
  file.create(".here")
}

test_that("recording goes back to the calling script when source() ends", {
  local_empty_session()
  writeLines(c("tinytrail::tinytrail('grandchild')", "saveRDS(1, 'g.rds')"), "grandchild.R")
  writeLines(c("tinytrail::tinytrail('child', ignore = 'skip')",
               "saveRDS(1, 'c1.rds')", "saveRDS(1, 'c_skip.rds')",
               "source('grandchild.R')", "saveRDS(1, 'c2.rds')"), "child.R")
  writeLines(c("tinytrail::tinytrail('main', ignore = 'other')",
               "saveRDS(1, 'm1.rds')", "source('child.R')", "saveRDS(1, 'm2.rds')",
               "saveRDS(1, 'm_skip.rds')", "saveRDS(1, 'm_other.rds')",
               "invisible(tinytrail::tinytrail_write('m3.rds'))"), "main.R")
  source("main.R")
  expect_identical(outputs_of("grandchild.R"), "g.rds")
  expect_setequal(outputs_of("child.R"), c("c1.rds", "c2.rds"))
  expect_setequal(outputs_of("main.R"), c("m1.rds", "m2.rds", "m_skip.rds", "m3.rds"))

  # Nothing is recorded any more once main.R has ended
  saveRDS(1, "later.rds")
  expect_false("later.rds" %in% outputs_of("main.R"))
  expect_false(inherits(saveRDS, "traceable"))
})

test_that("recording also goes back when tinytrail() was called outside source()", {
  local_empty_session()
  writeLines(c("tinytrail::tinytrail('child')", "saveRDS(1, 'c.rds')"), "child.R")
  tinytrail("main", name = "main.R",
            extra_hooks = list(fn = "my_save", arg = "path"))
  source("child.R")
  saveRDS(1, "m.rds")
  expect_identical(outputs_of("child.R"), "c.rds")
  expect_identical(outputs_of("main.R"), "m.rds")
})

test_that("recording goes back to the calling script when the sourced script fails", {
  local_empty_session()
  writeLines(c("tinytrail::tinytrail('child')", "stop('oops')"), "child.R")
  writeLines(c("tinytrail::tinytrail('main')", "try(source('child.R'), silent = TRUE)",
               "saveRDS(1, 'm.rds')"), "main.R")
  source("main.R")
  expect_identical(outputs_of("main.R"), "m.rds")
})

# Writes a report with the given lines of code in one chunk
write_report <- function(file, code) writeLines(c("```{r}", code, "```"), file)

test_that("recording goes back to the calling script when a report has been rendered", {
  skip_if_not_installed("knitr")
  local_empty_session()
  writeLines(c("tinytrail::tinytrail('child')", "saveRDS(1, 'c.rds')"), "child.R")
  write_report("report.Rmd", c(
    "tinytrail::tinytrail('report')", "saveRDS(1, 'r1.rds')",
    "source('child.R')", "saveRDS(1, 'r2.rds')"
  ))
  writeLines(c("tinytrail::tinytrail('main')", "saveRDS(1, 'm1.rds')",
               "knitr::knit('report.Rmd', quiet = TRUE)",
               "saveRDS(1, 'm2.rds')"), "main.R")
  suppressMessages(source("main.R"))
  expect_setequal(names(read_trail()$scripts),
                  c("child.R", "main.R", "report.Rmd", "test.R"))   # test.R: local_session()
  expect_identical(read_trail()$scripts[["main.R"]]$description, "main")
  expect_identical(outputs_of("child.R"), "c.rds")
  expect_identical(outputs_of("report.Rmd"), c("r1.rds", "r2.rds"))
  expect_identical(outputs_of("main.R"), c("m1.rds", "m2.rds"))
})

test_that("a report that fails or uses auto = FALSE doesn't affect the calling script", {
  skip_if_not_installed("knitr")
  local_empty_session()
  write_report("off.Rmd", c("tinytrail::tinytrail('off', auto = FALSE)", "saveRDS(1, 'off.rds')"))
  writeLines(c("```{r, error = FALSE}", "tinytrail::tinytrail('fails')", "stop('oops')", "```"), "fails.Rmd")
  tinytrail("main", name = "main.R")
  suppressMessages(knitr::knit("off.Rmd", quiet = TRUE))
  saveRDS(1, "m1.rds")
  suppressMessages(expect_error(knitr::knit("fails.Rmd", quiet = TRUE), "oops"))
  saveRDS(1, "m2.rds")
  expect_identical(outputs_of("off.Rmd"), "none")
  expect_identical(outputs_of("fails.Rmd"), "none")
  expect_identical(outputs_of("main.R"), c("m1.rds", "m2.rds"))
})

test_that("a child document that calls tinytrail() records the rest of the report", {
  skip_if_not_installed("knitr")
  local_empty_session()
  write_report("setup.Rmd", "tinytrail::tinytrail('report', name = 'report.Rmd')")
  writeLines(c("```{r, child = 'setup.Rmd'}", "```", "```{r}", "saveRDS(1, 'r.rds')", "```"), "report.Rmd")
  suppressMessages(knitr::knit("report.Rmd", quiet = TRUE))
  expect_identical(outputs_of("report.Rmd"), "r.rds")
})

test_that("the recording fixes work together", {
  skip_if_not_installed("knitr")
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "survey"))
  dir.create(file.path(tmp, "survey_out"))
  withr::local_dir(file.path(tmp, "survey"))
  local_session(getwd())
  .teardown_write_hooks()
  options(.tinytrail_recording = NULL, .tinytrail_current_script = NULL)
  file.create(".here")
  outside <- paste0(.find_root(), "_out/model.rds")

  writeLines(c("tinytrail::tinytrail('off', auto = FALSE)", "saveRDS(1, 'off.rds')"), "off.R")
  write_report("report.Rmd", c(
    "tinytrail::tinytrail('report', ignore = '_tmp_')", "source('off.R')",
    "saveRDS(1, 'r.rds')", "saveRDS(1, 'r_tmp_.rds')"
  ))
  writeLines(c(
    "tinytrail::tinytrail('main')",
    "source('off.R')",
    "knitr::knit('report.Rmd', quiet = TRUE)",
    "saveRDS(1, 'm_tmp_.rds')",
    sprintf("saveRDS(1, tinytrail::tinytrail_write('%s'))", outside),
    "tinytrail::tinytrail_the_end()"
  ), "main.R")
  suppressMessages(source("main.R"))
  expect_identical(outputs_of("off.R"), "none")
  expect_identical(outputs_of("report.Rmd"), "r.rds")
  expect_setequal(outputs_of("main.R"), c("m_tmp_.rds", outside))
  expect_match(read_trail()$scripts[["main.R"]]$script_runtime, "min$")
  expect_null(read_trail()$scripts[["report.Rmd"]]$script_runtime)
})

test_that("a script that calls tinytrail() twice is not resumed after it ends", {
  local_empty_session()
  writeLines(c("tinytrail::tinytrail('a')", "tinytrail::tinytrail('a')",
               "saveRDS(1, 'a.rds')"), "a.R")
  source("a.R")
  expect_false(inherits(saveRDS, "traceable"))
  expect_identical(outputs_of("a.R"), "a.rds")
})

test_that("auto = FALSE turns off recording from an earlier tinytrail() call", {
  local_empty_session()
  tinytrail("one", name = "one.R")
  saveRDS(1, "one.rds")
  tinytrail("two", name = "two.R", auto = FALSE)
  saveRDS(1, "two.rds")
  saveRDS(1, tinytrail_write("chosen.rds"))
  expect_identical(outputs_of("one.R"), "one.rds")
  expect_identical(outputs_of("two.R"), "chosen.rds")
})

test_that("auto = FALSE in a sourced script doesn't affect the calling script", {
  local_empty_session()
  writeLines(c("tinytrail::tinytrail('child', auto = FALSE)", "saveRDS(1, 'c.rds')"), "child.R")
  writeLines(c("tinytrail::tinytrail('main')", "source('child.R')", "saveRDS(1, 'm.rds')"), "main.R")
  source("main.R")
  expect_identical(outputs_of("child.R"), "none")
  expect_identical(outputs_of("main.R"), "m.rds")

  # The other way round: recording must not stay on in main.R
  writeLines(c("tinytrail::tinytrail('child')", "saveRDS(1, 'c.rds')"), "child.R")
  writeLines(c("tinytrail::tinytrail('main', auto = FALSE)", "source('child.R')", "saveRDS(1, 'm.rds')"), "main.R")
  source("main.R")
  expect_identical(outputs_of("child.R"), "c.rds")
  expect_identical(outputs_of("main.R"), "none")
})

test_that("a folder whose path starts with the project's path is outside the project", {
  tmp <- withr::local_tempdir()
  dir.create(file.path(tmp, "survey"))
  dir.create(file.path(tmp, "survey_out"))
  local_session(file.path(tmp, "survey"))
  file.create(".here")
  root    <- .find_root()
  outside <- paste0(root, "_out/model.rds")
  tinytrail_write(outside)
  tinytrail_write(file.path(root, "inside.rds"))
  expect_setequal(outputs_of("test.R"), c(outside, "inside.rds"))
})
