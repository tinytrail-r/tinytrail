# Tests for call-stack source() detection (issue #9).

local_clean_options <- function(envir = parent.frame()) {
  withr::local_options(
    .tinytrail_current_script = NULL,
    .tinytrail_registry_path  = NULL,
    .local_envir = envir
  )
}

recorded_outputs <- function(script) {
  reg <- yaml::read_yaml("_tinytrail.yaml")
  unlist(reg$scripts[[script]]$outputs)
}

test_that(".source_frame_idx() handles multiline anonymous functions on the stack", {
  idx <- (function() {
    x <- 1
    .source_frame_idx()
  })()
  expect_identical(idx, integer(0))
})

test_that("tinytrail_write() records output inside a multiline anonymous function", {
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  local_clean_options()
  tinytrail(name = "reprex.R", description = "test", data_source = "none",
            auto = FALSE)

  expect_no_message(
    (function() {
      x <- mtcars
      write.csv(x, tinytrail_write("out.csv"), row.names = FALSE)
    })(),
    message = "could not record"
  )
  expect_true(file.exists("out.csv"))
  expect_true(any(grepl("out.csv", recorded_outputs("reprex.R"), fixed = TRUE)))
})

test_that("source() detection still finds the script name", {
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  local_clean_options()
  writeLines(c(
    'tinytrail(description = "sourced", data_source = "none",',
    '          auto = FALSE)',
    '(function() {',
    '  x <- 1',
    '  tinytrail_write("sourced-out.csv")',
    '})()'
  ), "my_script.R")

  expect_no_message(source("my_script.R", local = new.env(parent = asNamespace("tinytrail"))), message = "could not record")
  expect_equal(getOption(".tinytrail_current_script"), "my_script.R")
  expect_true(any(grepl("sourced-out.csv", recorded_outputs("my_script.R"), fixed = TRUE)))
})

test_that("base::source() is detected as a source() call", {
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  local_clean_options()
  writeLines(c(
    'tinytrail(description = "sourced", data_source = "none",',
    '          auto = FALSE)'
  ), "ns_script.R")

  base::source("ns_script.R", local = new.env(parent = asNamespace("tinytrail")))
  expect_equal(getOption(".tinytrail_current_script"), "ns_script.R")
})

test_that(".knitr_source_name() maps knitr's working copies back to the source file", {
  tmp <- withr::local_tempdir()
  file.create(file.path(tmp, c("rapport.qmd", "notes.Rmd", "clean.R")))

  expect_equal(.knitr_source_name(file.path(tmp, "rapport.rmarkdown")), "rapport.qmd")
  expect_equal(.knitr_source_name(file.path(tmp, "notes.rmarkdown")), "notes.Rmd")
  expect_equal(.knitr_source_name(file.path(tmp, "clean.spin.Rmd")), "clean.R")
  expect_equal(.knitr_source_name(file.path(tmp, "clean.rmarkdown")), "clean.R")
  # Ordinary inputs are left alone
  expect_equal(.knitr_source_name(file.path(tmp, "notes.Rmd")), "notes.Rmd")
  # Source file not found: fall back to the most likely name
  expect_equal(.knitr_source_name(file.path(tmp, "missing.rmarkdown")), "missing.qmd")
})

test_that("a Quarto-style render records report.qmd, not report.rmarkdown", {
  skip_if_not_installed("knitr")
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  local_clean_options()
  writeLines("Package: testproject", "DESCRIPTION")
  doc <- c("```{r}", "tinytrail::tinytrail('report', auto = FALSE)", "```")
  writeLines(doc, "report.qmd")
  # Quarto knits a copy of the .qmd with the .rmarkdown extension
  writeLines(doc, "report.rmarkdown")

  suppressMessages(knitr::knit("report.rmarkdown", output = "report.md", quiet = TRUE))

  reg <- yaml::read_yaml("_tinytrail.yaml")
  expect_true("report.qmd" %in% names(reg$scripts))
  expect_false("report.rmarkdown" %in% names(reg$scripts))
})

test_that("rendering a plain .R script records script.R, not script.spin.Rmd", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("rmarkdown")
  skip_if_not(rmarkdown::pandoc_available())
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  local_clean_options()
  writeLines("Package: testproject", "DESCRIPTION")
  writeLines("tinytrail::tinytrail('spun', auto = FALSE)", "spun.R")

  suppressMessages(rmarkdown::render("spun.R", output_format = "md_document", quiet = TRUE))

  reg <- yaml::read_yaml("_tinytrail.yaml")
  expect_true("spun.R" %in% names(reg$scripts))
  expect_false("spun.spin.Rmd" %in% names(reg$scripts))
})

# Scripts with the same file name in different folders ------------------------

local_project <- function(envir = parent.frame()) {
  tmp <- withr::local_tempdir(.local_envir = envir)
  withr::local_dir(tmp, .local_envir = envir)
  local_clean_options(envir = envir)
  writeLines("Package: testproject", "DESCRIPTION")
  for (d in c("a", "b")) {
    dir.create(d)
    writeLines(c(
      sprintf("tinytrail::tinytrail('script in %s', auto = FALSE)", d),
      sprintf("tinytrail::tinytrail_write('%s.csv')", d),
      "tinytrail::tinytrail_dict(data.frame(x = 1), df_name = 'dat')",
      "suppressMessages(tinytrail::tinytrail_the_end())"
    ), file.path(d, "clean.R"))
  }
}

test_that("same-named scripts in different folders get separate entries", {
  local_project()
  source("a/clean.R")
  source(normalizePath("b/clean.R"))

  reg <- yaml::read_yaml("_tinytrail.yaml")
  expect_named(reg$scripts, c("a/clean.R", "b/clean.R"))
  expect_equal(reg$scripts[["a/clean.R"]]$description, "script in a")
  expect_equal(reg$scripts[["a/clean.R"]]$outputs, "a.csv")
  expect_equal(reg$scripts[["b/clean.R"]]$outputs, "b.csv")
  expect_match(reg$scripts[["a/clean.R"]]$script_runtime, "min")
  expect_named(reg$data_dictionary, c("a/clean.R", "b/clean.R"))

  source("a/clean.R")
  expect_length(yaml::read_yaml("_tinytrail.yaml")$scripts, 2L)
})

test_that("source(chdir = TRUE) and running from a subfolder give the same name", {
  local_project()
  source("a/clean.R", chdir = TRUE)
  withr::with_dir("b", source("clean.R"))
  expect_named(yaml::read_yaml("_tinytrail.yaml")$scripts, c("a/clean.R", "b/clean.R"))
})

test_that("rendered documents are named by their path in the project", {
  skip_if_not_installed("knitr")
  local_project()
  doc <- c("```{r}", "tinytrail::tinytrail('report', auto = FALSE)", "```")
  writeLines(doc, "a/report.qmd")
  writeLines(doc, "a/report.rmarkdown")
  withr::with_dir("a", suppressMessages(
    knitr::knit("report.rmarkdown", output = "report.md", quiet = TRUE)
  ))
  expect_named(yaml::read_yaml("_tinytrail.yaml")$scripts, "a/report.qmd")
})

test_that(".relative_script_name() falls back to the file name outside the root", {
  root  <- withr::local_tempdir()
  other <- withr::local_tempdir()
  dir.create(file.path(root, "a"))
  file.create(file.path(root, "a", "x.R"), file.path(other, "x.R"))
  expect_equal(.relative_script_name(file.path(root, "a", "x.R"), root), "a/x.R")
  expect_equal(.relative_script_name(file.path(other, "x.R"), root), "x.R")
  expect_equal(.relative_script_name("missing/x.R", root), "x.R")
})

old_trail <- function() {
  yaml::write_yaml(list(
    scripts = list(clean.R = list(description = "old", first_run = "2020-01-01 10:00",
                                  latest_run = "2020-01-02 10:00", outputs = "old.csv")),
    data_dictionary = list(clean.R = list(dat = list(columns = list("x"))))
  ), "_tinytrail.yaml")
}

test_that("a script in a subfolder takes over its old entry once", {
  local_project()
  old_trail()
  source("a/clean.R")
  reg <- yaml::read_yaml("_tinytrail.yaml")
  expect_named(reg$scripts, "a/clean.R")
  expect_named(reg$data_dictionary, "a/clean.R")
  expect_equal(reg$scripts[["a/clean.R"]]$first_run, "2020-01-01 10:00")

  source("b/clean.R")
  reg <- yaml::read_yaml("_tinytrail.yaml")
  expect_named(reg$scripts, c("a/clean.R", "b/clean.R"))
  expect_false(reg$scripts[["b/clean.R"]]$first_run == "2020-01-01 10:00")
})

test_that("the old entry is kept for a root script and for an explicit name", {
  local_project()
  old_trail()
  tinytrail("explicit", name = "a/clean.R", auto = FALSE)
  expect_true("clean.R" %in% names(yaml::read_yaml("_tinytrail.yaml")$scripts))

  old_trail()
  file.create("clean.R")
  source("a/clean.R")
  reg <- yaml::read_yaml("_tinytrail.yaml")
  expect_setequal(names(reg$scripts), c("clean.R", "a/clean.R"))
  expect_equal(reg$scripts[["clean.R"]]$first_run, "2020-01-01 10:00")
})

test_that("folder names that need quoting keep the trail readable", {
  local_project()
  dir.create("[old] #1")
  file.copy("a/clean.R", "[old] #1/clean.R")
  source("[old] #1/clean.R")
  source("b/clean.R")
  reg <- yaml::read_yaml("_tinytrail.yaml")
  expect_setequal(names(reg$data_dictionary), c("[old] #1/clean.R", "b/clean.R"))
})
