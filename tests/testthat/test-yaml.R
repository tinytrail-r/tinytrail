# Tests for tinytrail's own YAML writer and reader (#16). The yaml package,
# when installed, is the oracle: what we write must read back the same with
# yaml, and what yaml wrote must read the same with our reader.

tricky <- c(
  "plain.R", "my script.R", "sub dir/out.csv", "Did it: yes # no", "a #b", "a#b",
  "x:", "a:b", "-x", "- x", "-", "?x", ":x", "'q", "\"q", "a'b", "q\"",
  "yes", "no", "y", "N", "On", "off", "TRUE", "null", "Null", "~", "",
  "007", "08", "00", "+1", "-1", "1,000", "1_000", "0x1F", "1:30", "1.5", ".5",
  "1.", "1e3", "1.0e+3", "1.2.3", ".inf", "-.inf", ".nan", ".na",
  "2026-12-13", "2026-12-13 01:00", "2026-12-13T01:00:00Z", "<<",
  "#c", "a,b", "[x]", "{x}", "@x", "%x", "!x", "*x", "&x", "|x", ">x", "`x",
  "---", "...", " lead", "trail ", "x\ty", "back\\slash",
  "\u00e5 \u00e4 \u00f6", "a\u00a0b",
  "0,5", ".,", "01,", "~\u00e5", "null\u00e5", "yes\u00f6",
  "line1\nline2", "a\nb\n", "a\n\nb", "  lead\nb", "x \ny", "a\n\n"
)

long <- c(
  paste("A long description that libyaml wraps", strrep("word ", 15), "end"),
  paste0("Did you forget to add tinytrail() at the top of 'clean data.R'? ",
         "Outputs and data dictionary entries will not be recorded until tinytrail() is called."),
  paste0("'", strrep("quoted word ", 10)),
  paste0("tab\t", strrep("escaped word ", 10)),
  paste("Data:", strrep("  two  spaces", 8)),
  strrep("x", 100),
  "yes\u00f6\nb"  # not long, but yaml wraps it
)

trail_like <- function(strings) {
  scripts <- lapply(strings, function(s) {
    list(description = s, first_run = "2026-12-13 01:00", n_outputs = 2L,
         outputs = c(s, "b.csv"), pin_to_top = TRUE)
  })
  names(scripts) <- paste0("script", seq_along(strings), ".R")
  keys <- strings[!grepl("[\n\t]", strings) & nchar(strings) < 100]  # no complex keys
  extra <- setNames(lapply(keys, function(k) list(outputs = "none")), keys)
  list(scripts = c(scripts, extra),
       other = list(a = NULL, b = list(), c = list(list(e = 1L, f = "g"), list(e = 2L)),
                    d = list(c(1L, 2L), "x"), e = c(TRUE, FALSE), f = NA, g = 1.5,
                    h = 3, i = -0.5, j = Inf, k = NA_integer_))
}

as_lines <- function(text) strsplit(text, "\n", fixed = TRUE)[[1L]]

test_that("writer copies the yaml::as.yaml() layout for short values", {
  skip_if_not_installed("yaml")
  x <- trail_like(tricky)
  expect_identical(.yaml_format(x), as_lines(yaml::as.yaml(x)))
})

test_that("writer output reads back the same with yaml and with our reader", {
  skip_if_not_installed("yaml")
  x <- trail_like(c(tricky, long))
  ours <- .yaml_format(x)
  expected <- yaml::yaml.load(yaml::as.yaml(x))
  expect_identical(yaml::yaml.load(paste(ours, collapse = "\n")), expected)
  expect_identical(.yaml_parse(ours), expected)
})

test_that("writer never wraps long lines", {
  x <- trail_like(long)
  lines <- .yaml_format(x)
  expect_true(any(nchar(lines) > 100))
  # every line is a key or a list item, none is a wrapped continuation
  expect_true(all(grepl("^ *(-( |$)|[^ ].*:( |$))", lines)))
})

test_that("reader reads yaml::as.yaml() output, including wrapped lines, like read_yaml()", {
  skip_if_not_installed("yaml")
  ref <- yaml::as.yaml(trail_like(c(tricky, long)))
  expect_true(any(grepl("^ +word", as_lines(ref))))   # libyaml did wrap lines
  expect_identical(.yaml_parse(as_lines(ref)), yaml::yaml.load(ref))
})

test_that("reader handles hand-edited YAML like read_yaml()", {
  skip_if_not_installed("yaml")
  text <- c(
    "---",
    "# a comment",
    "scripts:",
    "",
    "  clean.R:   # trailing comment",
    "    description: \"double \\\"quoted\\\" \\u00e5 \\x41 tab\\tend\"",
    "    data_source: 'it''s",
    "      folded'",
    "    plain: one",
    "      two",
    "",
    "      three",
    "    outputs: [a.csv, 'b c.csv', \"d.csv\"]",
    "    nums: [1, 2.5, -3, 0x10, 017, .inf, ~, null, yes, Off]",
    "    flow_map: {a: 1, b: [x, y], c: }",
    "    empty_seq: []",
    "    empty_map: {}",
    "    nothing:",
    "    literal: |",
    "      line 1",
    "",
    "        indented",
    "    strip: |-",
    "      no newline",
    "    keep: |+",
    "      kept",
    "",
    "    folded: >",
    "      folded",
    "      text",
    "",
    "      para",
    "    seq_of_maps:",
    "    - name: x",
    "      size: 1",
    "    - name: y",
    "    -   - nested",
    "        - seq",
    "    indented_seq:",
    "      - a",
    "      - b",
    "    multi_dq: \"first",
    "      second \\",
    "      third\"",
    "..."
  )
  expect_identical(.yaml_parse(text), yaml::yaml.load(paste(text, collapse = "\n")))
})

test_that("reader stops with the line number on YAML it can't read", {
  bad <- list(
    c(": invalid ]["),
    c("a: 1", "a: 2"),
    c("a: 'never closed"),
    c("a:", "  b: 1", " c: 2"),
    c("a: &anchor 1"),
    c("a: [1, 2"),
    c("a: 1", "\tb: 2")
  )
  for (text in bad) {
    expect_error(.yaml_parse(text, "trail"), "could not read trail, line [0-9]+")
  }
})

test_that("an unreadable trail file is never overwritten", {
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  withr::local_options(.tinytrail_current_script = NULL, .tinytrail_registry_path = NULL)
  bad <- c("scripts:", "  a.R:", "    description: 'never closed")
  writeLines(bad, "_tinytrail.yaml")

  expect_error(tinytrail("test", name = "b.R", auto = FALSE), "line 3")
  expect_identical(readLines("_tinytrail.yaml"), bad)

  options(.tinytrail_current_script = "b.R")
  expect_message(tinytrail_write("out.csv"), "could not record")
  expect_identical(readLines("_tinytrail.yaml"), bad)
})

test_that("trail file starts with a header naming the tinytrail version", {
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  withr::local_options(.tinytrail_current_script = NULL, .tinytrail_registry_path = NULL)
  tinytrail("test", name = "a.R", auto = FALSE)
  lines <- readLines("_tinytrail.yaml")
  expect_identical(lines[1:2], .trail_header())
  expect_match(lines[1L], paste0("tinytrail ", .tinytrail_version()), fixed = TRUE)
  expect_identical(lines[3L], "scripts:")
})

test_that("a trail written by 0.2.0 (yaml::as.yaml) is upgraded with a minimal diff", {
  skip_if_not_installed("yaml")
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  withr::local_options(.tinytrail_current_script = NULL, .tinytrail_registry_path = NULL)

  old <- list(scripts = list(
    `clean data.R` = list(description = long[1], data_source = "Survey: 2026",
                          first_run = "2026-12-01 10:00", latest_run = "2026-12-01 10:00",
                          n_outputs = 1L, outputs = "out.csv"),
    `z.R` = list(warning = long[2])
  ))
  old_lines <- as_lines(yaml::as.yaml(old))
  writeLines(old_lines, "_tinytrail.yaml")

  # tinytrail_write() rewrites the file without changing its content
  options(.tinytrail_current_script = "clean data.R")
  tinytrail_write("out.csv")
  new_lines <- readLines("_tinytrail.yaml")

  expect_identical(read_trail(), yaml::yaml.load(yaml::as.yaml(old)))
  added   <- setdiff(new_lines, old_lines)
  removed <- setdiff(old_lines, new_lines)
  expect_identical(added, c(.trail_header(),
                            paste0("    description: ", long[1]),
                            paste0("    warning: ", long[2])))
  # only the halves of the two wrapped values are gone
  expect_length(removed, 4L)
})

test_that("a trail written by a newer tinytrail gives a message once", {
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  withr::local_options(.tinytrail_current_script = NULL, .tinytrail_registry_path = NULL,
                       .tinytrail_newer_warned = NULL)
  writeLines(c("# Project trail written by the R package tinytrail 99.0.0.",
               "scripts:", "  a.R:", "    description: x"), "_tinytrail.yaml")
  expect_message(tinytrail("test", name = "b.R", auto = FALSE), "99.0.0")
  expect_no_message(tinytrail("test", name = "b.R", auto = FALSE),
                    message = "Consider updating")
  expect_named(read_trail()$scripts, c("a.R", "b.R"))
})

test_that("data dictionary keys with ': ' are quoted", {
  skip_if_not_installed("yaml")
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  withr::local_options(.tinytrail_current_script = NULL, .tinytrail_registry_path = NULL)
  tinytrail("test", name = "step: 1.R", auto = FALSE)
  tinytrail_dict(data.frame(x = c("\u00e5", "b")), df_name = "raw: data", sample_values = FALSE)
  dd <- read_trail()$data_dictionary
  expect_named(dd, "step: 1.R")
  expect_named(dd[["step: 1.R"]], "raw: data")
})

test_that("text with line breaks in the data dictionary is kept and read back", {
  tmp <- withr::local_tempdir()
  withr::local_dir(tmp)
  withr::local_options(.tinytrail_current_script = NULL, .tinytrail_registry_path = NULL)
  tinytrail("test", name = "a.R", auto = FALSE)
  df <- data.frame(comment = "line 1\nline 2", tab = "a\tb", ctrl = "a\001b", check = "it's")
  names(df)[4L] <- "two\nlines"
  tinytrail_dict(df, df_name = "df")
  tinytrail_write("out.csv")

  reg <- read_trail()
  expect_identical(lapply(reg$data_dictionary$a.R$df$columns, unlist), as.list(df))
  expect_identical(reg$scripts$a.R$outputs, "out.csv")
})

test_that("reader handles line breaks in an inline collection, as 0.2.0 wrote them", {
  skip_if_not_installed("yaml")
  text <- c(
    "columns:",
    "  'comment': ['line 1",
    "line 2', 'it''s # text",
    "",
    "",
    "  new, [paragraph]', null]  # a comment",
    "  'b': [1,   # one",
    "    2, 'x #y',",
    "    \"c \\",
    "    d\"]",
    "  'c': [3]"
  )
  expect_identical(.yaml_parse(text), yaml::yaml.load(paste(text, collapse = "\n")))
})

test_that("reader handles keys over 128 characters, which yaml writes as '? key'", {
  skip_if_not_installed("yaml")
  keys <- c(strrep("x", 140), strrep("long name: ", 15), paste0(strrep("dir/", 40), "\u00e5.R"))
  for (value in list("a", list(d = "x", outputs = c("a", "b")), c("a", "b"), list(list(a = 1L)))) {
    ref <- yaml::as.yaml(list(scripts = setNames(list(value, value, value), keys)))
    expect_match(ref, "\n  ? ", fixed = TRUE)
    expect_identical(.yaml_parse(as_lines(ref)), yaml::yaml.load(ref))
  }
  expect_error(.yaml_parse(c("a:", "  ? b", "  c: 1")), "line 2")
})
