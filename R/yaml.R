# Minimal YAML writer and reader for the trail file, so that tinytrail needs no
# YAML package (#16).
#
# Writer: copies the layout of yaml::as.yaml() (2-space indent, `- ` items at
# the indent of their key, the same quoting rules), except that long lines are
# never wrapped.
# Reader: reads the block YAML that the writer and yaml::as.yaml() produce
# (including lines that libyaml wrapped at 80 columns), inline `[a, b]` and
# `{k: v}` collections, `|`/`>` blocks, comments, and light hand edits. It
# returns the same R objects as yaml::read_yaml(). Anything else (anchors,
# tags, complex keys) stops with an error naming the line, so an unreadable
# trail is never overwritten.

# ---------------------------------------------------------------------------
# Writer
# ---------------------------------------------------------------------------

# Plain strings that yaml would read as another type (YAML 1.1, as resolved by
# the yaml package) and must therefore be quoted.
.YAML_IMPLICIT_RE <- paste0("^(", paste(c(
  "~|null|Null|NULL",
  "y|Y|yes|Yes|YES|n|N|no|No|NO|true|True|TRUE|false|False|FALSE",
  "on|On|ON|off|Off|OFF",
  "[-+]?(0|[1-9][0-9,]*)",                        # int
  "[-+]?0[0-7,]+",                                # octal
  "[-+]?0x[0-9a-fA-F,]+",                         # hex
  "[-+]?[0-9]+(:[0-5]?[0-9])+(\\.[0-9]*)?",       # base 60
  "[-+]?([0-9][0-9,]*)?\\.[0-9,]*([eE][-+][0-9]+)?",   # float
  "[-+]?\\.(inf|Inf|INF)",
  "\\.(nan|NaN|NAN)",
  "\\.na(\\.real|\\.integer|\\.character)?",
  "[0-9]{4}-[0-9]{2}-[0-9]{2}",                   # date
  "[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}[Tt][0-9]{1,2}:[0-9]{2}:[0-9]{2}(\\.[0-9]*)?(Z|[-+][0-9]{1,2}(:[0-9]{2})?)?",
  "<<"
), collapse = "|"), ")$")

# The yaml package reads e.g. "null\u00e5" or "yes\u00f6" as NULL or TRUE, also in
# a `|` block, so strings that start like this are always quoted.
.YAML_MISREAD_RE <- paste0(
  "^(~|<<|null|Null|NULL|yes|Yes|YES|no|No|NO|true|True|TRUE|false|False|FALSE|",
  "on|On|ON|off|Off|OFF|[-+]?\\.(inf|Inf|INF)|\\.(nan|NaN|NAN)|",
  "\\.na(\\.real|\\.integer|\\.character)?)[^\001-\177]"
)

# Strings starting or ending with a space, starting with an indicator, or
# containing ": " or " #" can't be plain.
.YAML_QUOTE_RE <- "^ | $|^(---|\\.\\.\\.)|^[\\]\\[#,{}&*!|>'\"%@`]|^[?:-]( |$)|: |:$| #"

# How yaml::as.yaml() writes each string in `s`: "plain", "single", "double"
# or "literal" (a `|` block). Keys can't be blocks. Vectorised, for speed.
.yaml_style <- function(s, key = FALSE) {
  s  <- enc2utf8(as.character(s))
  ok <- !is.na(s) & validUTF8(s)
  s[!ok] <- ""
  special <- grepl("[\001-\011\013-\037\177]", s)
  nonascii <- which(grepl("[^\001-\177]", s, useBytes = TRUE))
  special[nonascii] <- special[nonascii] | vapply(s[nonascii], function(x) {
    cp <- utf8ToInt(x)
    any((cp >= 128L & cp < 160L) | cp %in% c(0x2028L, 0x2029L, 0xFEFFL, 0xFFFEL, 0xFFFFL))
  }, logical(1L))
  misread <- grepl(.YAML_MISREAD_RE, s)
  quote <- misread | !ok | !nzchar(s) | grepl(.YAML_QUOTE_RE, s, perl = TRUE) | grepl(.YAML_IMPLICIT_RE, s)
  out <- ifelse(quote, "single", "plain")
  lit <- !special & grepl("\n", s, fixed = TRUE)
  out[lit] <- if (key) "double" else
    ifelse(misread[lit] | grepl(" \n| $", s[lit]), "double", "literal")
  out[special] <- "double"
  out
}

.yaml_double <- function(s) {
  named <- c("0" = "\\0", "7" = "\\a", "8" = "\\b", "9" = "\\t", "10" = "\\n",
             "11" = "\\v", "12" = "\\f", "13" = "\\r", "27" = "\\e",
             "34" = "\\\"", "92" = "\\\\", "133" = "\\N", "8232" = "\\L",
             "8233" = "\\P")
  out <- vapply(utf8ToInt(enc2utf8(s)), function(cp) {
    if (!is.na(named[as.character(cp)])) return(named[[as.character(cp)]])
    if (cp < 32L || cp == 127L || (cp >= 128L && cp < 160L) || cp == 0xFEFFL)
      return(if (cp <= 0xFFL) sprintf("\\x%02X", cp) else sprintf("\\u%04X", cp))
    intToUtf8(cp)
  }, character(1L))
  paste0("\"", paste(out, collapse = ""), "\"")
}

# Strings as scalars or keys, quoted the way yaml::as.yaml() does. NA where
# `style` is "literal" (the caller writes a block).
.yaml_string <- function(s, key = FALSE, style = .yaml_style(s, key)) {
  out <- s
  sq <- style == "single"
  dq <- style == "double"
  out[sq] <- paste0("'", gsub("'", "''", s[sq], fixed = TRUE), "'")
  out[dq] <- vapply(s[dq], .yaml_double, character(1L), USE.NAMES = FALSE)
  out[style == "literal"] <- NA_character_
  out
}

.yaml_number <- function(v) {
  if (is.nan(v)) return(".nan")
  if (is.infinite(v)) return(if (v > 0) ".inf" else "-.inf")
  s <- sprintf("%.15g", v)
  if (!grepl("[.e]", s)) return(paste0(s, ".0"))
  if (!grepl(".", s, fixed = TRUE)) return(sub("e", ".0e", s, fixed = TRUE))
  s
}

# Lines of a `|` block for string `s` whose content goes at `indent`.
.yaml_literal <- function(s, indent) {
  hint  <- if (grepl("^[ \n]", s)) "2" else ""
  chomp <- if (!endsWith(s, "\n")) "-" else if (s == "\n" || endsWith(s, "\n\n")) "+" else ""
  body  <- if (endsWith(s, "\n")) substr(s, 1L, nchar(s) - 1L) else s
  lines <- regmatches(body, gregexpr("\n", body, fixed = TRUE), invert = TRUE)[[1L]]
  lines <- ifelse(lines == "", "", paste0(strrep(" ", indent), lines))
  list(head = paste0(" |", hint, chomp), body = lines)
}

# Atomic values as yaml::as.yaml() writes them; NA for strings that need a
# `|` block. Vectorised.
.yaml_scalars <- function(v) {
  if (is.factor(v)) v <- as.character(v)
  v <- unname(v)
  if (is.logical(v)) return(ifelse(is.na(v), ".na", ifelse(v, "yes", "no")))
  if (is.integer(v)) return(ifelse(is.na(v), ".na.integer", as.character(v)))
  if (is.double(v)) {
    return(vapply(v, function(d) if (is.na(d) && !is.nan(d)) ".na.real" else .yaml_number(d),
                  character(1L)))
  }
  v <- as.character(v)
  out <- .yaml_string(v)
  out[is.na(v)] <- ".na.character"
  out
}

# One value that does not fit on its key's or dash's line: `head` goes after
# "key:" or "-", `body` holds the lines below. `indent` is that line's indent.
.yaml_node <- function(x, indent) {
  if (is.null(x)) return(list(head = " ~", body = character()))
  if (length(x) == 0L)
    return(list(head = if (is.null(names(x))) " []" else " {}", body = character()))
  if (is.list(x) && !is.null(names(x))) return(list(head = "", body = .yaml_map_lines(x, indent + 2L)))
  if (is.list(x) || length(x) > 1L) return(list(head = "", body = .yaml_seq_lines(x, indent)))
  .yaml_literal(as.character(x), indent + 2L)
}

.yaml_map_lines <- function(x, indent) {
  keys  <- paste0(strrep(" ", indent), .yaml_string(names(x), key = TRUE), ":")
  heads <- rep(NA_character_, length(x))
  one   <- vapply(x, function(v) is.atomic(v) && length(v) == 1L, logical(1L))
  chr   <- one & vapply(x, function(v) is.character(v) || is.factor(v), logical(1L))
  if (any(chr)) heads[chr] <- .yaml_scalars(vapply(x[chr], as.character, character(1L)))
  if (any(one & !chr)) heads[one & !chr] <- vapply(x[one & !chr], .yaml_scalars, character(1L))
  unlist(lapply(seq_along(x), function(i) {
    if (!is.na(heads[i])) return(paste0(keys[i], " ", heads[i]))
    node <- .yaml_node(x[[i]], indent)
    c(paste0(keys[i], node$head), node$body)
  }), use.names = FALSE)
}

.yaml_seq_lines <- function(x, indent) {
  pad <- strrep(" ", indent)
  if (is.atomic(x)) {
    heads <- .yaml_scalars(x)
    if (!anyNA(heads)) return(paste0(pad, "- ", heads))
    x <- as.list(unname(x))
  }
  unlist(lapply(seq_along(x), function(i) {
    item <- x[[i]]
    if (is.atomic(item) && length(item) == 1L) {
      head <- .yaml_scalars(item)
      if (!is.na(head)) return(paste0(pad, "- ", head))
    }
    if (length(item) > 0L && (is.list(item) || length(item) > 1L)) {
      # Write the item one level deeper, then put the dash on its first line.
      lines <- if (is.list(item) && !is.null(names(item))) {
        .yaml_map_lines(item, indent + 2L)
      } else {
        .yaml_seq_lines(item, indent + 2L)
      }
      lines[1L] <- paste0(pad, "- ", substring(lines[1L], indent + 3L))
      return(lines)
    }
    node <- .yaml_node(item, indent)
    c(paste0(pad, "-", node$head), node$body)
  }), use.names = FALSE)
}

# The lines of a named list as yaml::as.yaml() would write them (unwrapped).
.yaml_format <- function(x) .yaml_map_lines(x, 0L)

# ---------------------------------------------------------------------------
# Reader
# ---------------------------------------------------------------------------

# Type of a plain scalar, as yaml::read_yaml() resolves it.
.yaml_resolve <- function(s) {
  if (s %in% c("", "~", "null", "Null", "NULL")) return(NULL)
  if (s %in% c("y", "Y", "yes", "Yes", "YES", "true", "True", "TRUE", "on", "On", "ON")) return(TRUE)
  if (s %in% c("n", "N", "no", "No", "NO", "false", "False", "FALSE", "off", "Off", "OFF")) return(FALSE)
  if (!substr(s, 1L, 1L) %in% c(0:9, "-", "+", ".")) return(s)
  if (grepl("^[-+]?(0|[1-9][0-9]*)$", s)) {
    v <- as.numeric(s)
    return(if (abs(v) <= .Machine$integer.max) as.integer(v) else v)
  }
  sgn <- if (startsWith(s, "-")) -1L else 1L
  if (grepl("^[-+]?0[0-7]+$", s)) return(sgn * strtoi(sub("^[-+]?0", "", s), 8L))
  if (grepl("^[-+]?0x[0-9a-fA-F]+$", s)) return(sgn * strtoi(sub("^[-+]?0x", "", s), 16L))
  if (grepl("^[-+]?([0-9]+\\.[0-9]*|\\.[0-9]+)([eE][-+][0-9]+)?$", s)) return(as.numeric(s))
  if (grepl("^[-+]?\\.(inf|Inf|INF)$", s)) return(sgn * Inf)
  if (grepl("^\\.(nan|NaN|NAN)$", s)) return(NaN)
  switch(s,
    ".na" = NA, ".na.real" = NA_real_, ".na.integer" = NA_integer_,
    ".na.character" = NA_character_, s
  )
}

# A sequence becomes an atomic vector when all items are single values of the
# same type, as in yaml::read_yaml().
.yaml_simplify <- function(items) {
  if (length(items) == 0L) return(list())
  single <- vapply(items, function(v) !is.list(v) && length(v) == 1L, logical(1L))
  if (all(single) && length(unique(vapply(items, \(v) class(v)[1L], ""))) == 1L)
    return(unlist(items))
  items
}

# Undo the escapes of a double-quoted scalar. NULL if an escape is invalid.
.yaml_unescape <- function(s) {
  if (!grepl("\\", s, fixed = TRUE)) return(s)
  simple <- c(a = 7L, b = 8L, t = 9L, "\t" = 9L, n = 10L, v = 11L, f = 12L,
              r = 13L, e = 27L, " " = 32L, "\"" = 34L, "/" = 47L, "\\" = 92L,
              N = 0x85L, "_" = 0xA0L, L = 0x2028L, P = 0x2029L)
  cp  <- utf8ToInt(s)
  out <- integer()
  i   <- 1L
  while (i <= length(cp)) {
    if (cp[i] != 92L) {
      out <- c(out, cp[i])
      i <- i + 1L
      next
    }
    if (i == length(cp)) return(NULL)
    e <- intToUtf8(cp[i + 1L])
    i <- i + 2L
    if (e %in% names(simple)) {
      out <- c(out, simple[[e]])
    } else if (e %in% c("x", "u", "U")) {
      k <- c(x = 2L, u = 4L, U = 8L)[[e]]
      if (i + k - 1L > length(cp)) return(NULL)
      v <- strtoi(intToUtf8(cp[i:(i + k - 1L)]), 16L)
      if (is.na(v) || v == 0L) return(NULL)
      out <- c(out, v)
      i <- i + k
    } else {
      return(NULL)
    }
  }
  intToUtf8(out)
}

# Join the physical lines of a quoted scalar (YAML line folding).
.yaml_fold_quoted <- function(segs, double) {
  out <- segs[1L]
  empties <- 0L
  for (j in seq_along(segs)[-1L]) {
    s <- segs[j]
    if (j < length(segs) && !nzchar(trimws(s))) {
      empties <- empties + 1L
      next
    }
    s <- sub("^[ \t]+", "", s)
    trail <- regmatches(out, regexpr("\\\\*$", out))
    if (double && empties == 0L && nchar(trail) %% 2L == 1L) {
      out <- paste0(substr(out, 1L, nchar(out) - 1L), s)   # escaped line break
    } else {
      out <- sub("[ \t]+$", "", out)
      out <- paste0(out, if (empties > 0L) strrep("\n", empties) else " ", s)
    }
    empties <- 0L
  }
  out
}

# Parse YAML text given as lines. `label` names the file in error messages.
.yaml_parse <- function(lines, label = "YAML text") {
  lines <- sub("\r$", "", enc2utf8(lines))
  if (length(lines)) lines[1L] <- sub("^\ufeff", "", lines[1L])
  n   <- length(lines)
  pos <- 1L

  fail <- function(msg, line = pos) {
    stop(sprintf("could not read %s, line %d: %s", label, line, msg), call. = FALSE)
  }
  # Per-line facts, computed once for speed
  empty   <- grepl("^[ \t]*$", lines)
  blank   <- empty | grepl("^[ \t]*#", lines)
  doc_end <- grepl("^(---|\\.\\.\\.)([ \t]|$)", lines)
  indents <- attr(regexpr("^ *", lines), "match.length")
  tabbed  <- !empty & grepl("^ *\t", lines)
  # Moves to the next line with content; FALSE at the end of the document.
  skip_blank <- function() {
    while (pos <= n && blank[pos]) pos <<- pos + 1L
    pos <= n && !doc_end[pos]
  }
  indent_of <- function(k) {
    if (tabbed[k]) fail("tab used for indentation", k)
    indents[k]
  }
  is_dash <- function(content) content == "-" || startsWith(content, "- ")
  # "? key" on one line and ": value" on the next: yaml writes keys over 128
  # characters this way.
  is_long_key <- function(content) startsWith(content, "? ")
  strip_comment <- function(s) {
    if (!grepl("#", s, fixed = TRUE)) return(s)
    m <- regexpr("(^|[ \t])#", s)
    if (m == -1L) s else substr(s, 1L, m - 1L)
  }
  close_quote <- function(s, q) {
    pat <- if (q == "'") "^(?:[^']|'')*+'" else "^(?:[^\"\\\\]|\\\\.)*+\""
    m <- regexpr(pat, s, perl = TRUE)
    if (m == -1L) -1L else attr(m, "match.length")
  }

  # "key: rest" -> list(key, rest); NULL when `content` is not a mapping entry.
  split_key <- function(content, line = pos) {
    first <- substr(content, 1L, 1L)
    if (first %in% c("'", "\"")) {
      end <- close_quote(substring(content, 2L), first)
      if (end == -1L) return(NULL)
      raw  <- substr(content, 2L, end)
      rest <- substring(content, end + 2L)
      if (!grepl("^[ \t]*:([ \t]|$)", rest)) return(NULL)
      key <- if (first == "'") gsub("''", "'", raw, fixed = TRUE) else .yaml_unescape(raw)
      if (is.null(key)) fail("invalid escape in key", line)
      return(list(key = key, rest = sub("^[ \t]*:[ \t]*", "", rest)))
    }
    if (first %in% c("[", "{", "|", ">", "#") || is_dash(content)) return(NULL)
    m <- regexpr(":([ \t]+|$)", content)
    if (m == -1L) return(NULL)
    key <- substr(content, 1L, m - 1L)
    if (grepl("#", key, fixed = TRUE) && grepl("[ \t]#", key)) return(NULL)
    if (endsWith(key, " ") || endsWith(key, "\t")) key <- trimws(key)
    if (!nzchar(key)) fail("missing key before ':'", line)
    if (first %in% c("&", "*", "!") || (first == "?" && grepl("^[?]([ \t]|$)", key)))
      fail("anchors, aliases, tags and empty '?' keys are not supported", line)
    list(key = key, rest = substring(content, m + attr(m, "match.length")))
  }

  # A value that starts on line `ln` with text `rest` (after "key:" or "- ").
  # `owner` is the indentation of that key or dash.
  parse_value <- function(rest, ln, owner, in_seq) {
    if (endsWith(rest, " ") || endsWith(rest, "\t")) rest <- sub("[ \t]+$", "", rest)
    if (startsWith(rest, "#")) rest <- ""
    if (!nzchar(rest)) {
      k <- pos
      while (k <= n && blank[k]) k <- k + 1L
      if (k > n) return(NULL)
      ind <- indent_of(k)
      content <- substring(lines[k], ind + 1L)
      if (ind > owner || (!in_seq && ind == owner && is_dash(content))) {
        pos <<- k
        return(parse_block(ind))
      }
      return(NULL)
    }
    first <- substr(rest, 1L, 1L)
    if (first %in% c("|", ">")) return(parse_block_scalar(rest, ln, owner))
    if (first %in% c("[", "{")) return(parse_flow(rest, ln))
    if (first %in% c("'", "\"")) return(parse_quoted(rest, ln))
    if (first %in% c("&", "*", "!", "%", "@", "`"))
      fail("anchors, aliases and tags are not supported", ln)
    parse_plain(rest, ln, owner)
  }

  parse_plain <- function(rest, ln, owner) {
    text <- strip_comment(rest)
    commented <- !identical(text, rest)
    if (endsWith(text, " ") || endsWith(text, "\t")) text <- sub("[ \t]+$", "", text)
    if (!commented) {
      k <- pos
      empties <- 0L
      while (k <= n) {
        l <- lines[k]
        if (empty[k]) {
          empties <- empties + 1L
          k <- k + 1L
          next
        }
        if (indent_of(k) <= owner) break
        content <- trimws(l)
        if (startsWith(content, "#")) break
        if (!is.null(split_key(content, k)))
          fail("unexpected 'key: value' inside a value", k)
        part <- strip_comment(content)
        text <- paste0(text, if (empties > 0L) strrep("\n", empties) else " ", trimws(part))
        empties <- 0L
        k <- k + 1L
        pos <<- k
        if (!identical(part, content)) break
      }
    }
    .yaml_resolve(text)
  }

  # Quoted scalar at the start of `rest`, which may go on over the next lines.
  # Returns its value and the text after the closing quote.
  read_quoted <- function(rest, ln) {
    q <- substr(rest, 1L, 1L)
    s <- substring(rest, 2L)
    segs <- character()
    while ((end <- close_quote(s, q)) == -1L) {
      segs <- c(segs, s)
      if (pos > n) fail("quoted value is never closed", ln)
      s <- lines[pos]
      pos <<- pos + 1L
    }
    text  <- .yaml_fold_quoted(c(segs, substr(s, 1L, end - 1L)), double = q == "\"")
    value <- if (q == "'") gsub("''", "'", text, fixed = TRUE) else .yaml_unescape(text)
    if (is.null(value)) fail("invalid escape in double-quoted value", ln)
    list(value = value, after = substring(s, end + 1L))
  }

  parse_quoted <- function(rest, ln) {
    res   <- read_quoted(rest, ln)
    after <- trimws(res$after)
    if (nzchar(after) && !startsWith(after, "#"))
      fail("unexpected text after a quoted value", pos - 1L)
    res$value
  }

  parse_block_scalar <- function(header, ln, owner) {
    h <- regmatches(header, regexec("^([|>])([1-9]?)([-+]?)([1-9]?)[ \t]*(#.*)?$", header))[[1L]]
    if (length(h) == 0L) fail("invalid block scalar header", ln)
    digit <- paste0(h[3L], h[5L])
    chomp <- h[4L]
    bi <- if (nzchar(digit)) owner + as.integer(digit) else NA_integer_
    k <- pos
    if (is.na(bi)) {
      while (k <= n && empty[k]) k <- k + 1L
      bi <- if (k <= n) indent_of(k) else owner + 1L
      if (bi <= owner) bi <- owner + 1L
      k <- pos
    }
    content <- character()
    while (k <= n) {
      l <- lines[k]
      if (grepl("^ *$", l)) {
        content <- c(content, if (nchar(l) > bi) substring(l, bi + 1L) else "")
      } else if (indent_of(k) >= bi) {
        content <- c(content, substring(l, bi + 1L))
      } else {
        break
      }
      k <- k + 1L
    }
    pos <<- k
    nonempty <- which(nzchar(content))
    last <- if (length(nonempty)) max(nonempty) else 0L
    trailing <- length(content) - last
    body <- content[seq_len(last)]
    text <- if (h[2L] == "|") {
      paste(body, collapse = "\n")
    } else {
      out <- ""
      breaks <- 0L
      prev_more <- FALSE
      for (j in seq_along(body)) {
        b <- body[j]
        if (!nzchar(b)) {
          breaks <- breaks + 1L
          next
        }
        more <- startsWith(b, " ")
        out <- if (j == 1L || !nzchar(out) && breaks == 0L) {
          paste0(out, strrep("\n", breaks), b)
        } else if (breaks == 0L) {
          paste0(out, if (more || prev_more) "\n" else " ", b)
        } else {
          paste0(out, strrep("\n", breaks + (more || prev_more)), b)
        }
        breaks <- 0L
        prev_more <- more
      }
      out
    }
    if (chomp == "-") return(text)
    if (chomp == "+") return(paste0(text, strrep("\n", trailing + (last > 0L))))
    if (last > 0L) paste0(text, "\n") else ""
  }

  # Inline [..] / {..} collections, which may continue on following lines.
  parse_flow <- function(rest, ln) {
    s <- rest
    j <- 1L
    peek <- function() {
      repeat {
        while (j <= nchar(s) && substr(s, j, j) %in% c(" ", "\t")) j <<- j + 1L
        comment <- substr(s, j, j) == "#" && (j == 1L || substr(s, j - 1L, j - 1L) %in% c(" ", "\t"))
        if (j <= nchar(s) && !comment) return(substr(s, j, j))
        if (pos > n) fail("'[' or '{' is never closed", ln)
        s <<- paste0(" ", trimws(lines[pos]))
        j <<- 1L
        pos <<- pos + 1L
      }
    }
    expect_sep <- function(close) {
      ch <- peek()
      if (ch == ",") {
        j <<- j + 1L
        return(FALSE)
      }
      if (ch == close) {
        j <<- j + 1L
        return(TRUE)
      }
      fail(sprintf("expected ',' or '%s' in an inline collection", close), ln)
    }
    scalar <- function(stop_colon) {
      ch <- peek()
      if (ch %in% c("'", "\"")) {
        res <- read_quoted(substring(s, j), ln)
        s <<- res$after
        j <<- 1L
        return(res$value)
      }
      rest_s <- substring(s, j)
      pat <- if (stop_colon) "[],{}]|:([ \t]|$)| #" else "[],{}]| #"
      m <- regexpr(pat, rest_s)
      end <- if (m == -1L) nchar(rest_s) else m - 1L
      j <<- j + end
      .yaml_resolve(trimws(substr(rest_s, 1L, end)))
    }
    value <- function() {
      ch <- peek()
      if (ch == "[") {
        j <<- j + 1L
        items <- list()
        if (peek() == "]") {
          j <<- j + 1L
          return(list())
        }
        repeat {
          items <- c(items, list(value()))
          if (expect_sep("]")) break
        }
        return(.yaml_simplify(items))
      }
      if (ch == "{") {
        j <<- j + 1L
        res <- structure(list(), names = character())
        if (peek() == "}") {
          j <<- j + 1L
          return(res)
        }
        repeat {
          key <- scalar(stop_colon = TRUE)
          key <- if (is.null(key)) "" else as.character(key)
          val <- NULL
          if (peek() == ":") {
            j <<- j + 1L
            if (!peek() %in% c(",", "}")) val <- value()
          }
          res <- c(res, structure(list(val), names = key))
          if (expect_sep("}")) break
        }
        return(res)
      }
      scalar(stop_colon = FALSE)
    }
    out <- value()
    after <- trimws(substring(s, j))
    if (nzchar(after) && !startsWith(after, "#"))
      fail("unexpected text after an inline collection", pos - 1L)
    out
  }

  parse_map <- function(ind) {
    res <- structure(list(), names = character())
    while (skip_blank()) {
      li <- indent_of(pos)
      if (li < ind) break
      if (li > ind) fail("unexpected indentation")
      content <- substring(lines[pos], ind + 1L)
      if (is_dash(content)) break
      ln <- pos
      if (is_long_key(content)) {
        pos <<- pos + 1L
        key <- parse_value(sub("^[?][ \t]+", "", content), ln, ind, in_seq = TRUE)
        if (is.list(key) || length(key) != 1L) fail("only text can be a '?' key", ln)
        key <- as.character(key)
        if (!skip_blank() || indent_of(pos) != ind || !grepl("^ *:([ \t]|$)", lines[pos]))
          fail("expected ': value' after a '?' key", ln)
        val <- parse_after_mark(ind)
      } else {
        kv <- split_key(content)
        if (is.null(kv)) fail("expected 'key: value'")
        key <- kv$key
        pos <<- pos + 1L
        val <- parse_value(kv$rest, ln, ind, in_seq = FALSE)
      }
      if (key %in% names(res)) fail(sprintf("duplicate key '%s'", key), ln)
      res <- c(res, structure(list(val), names = key))
    }
    res
  }

  # The value after the "-" of a list item or the ":" that follows a "?" key,
  # where that mark is at column `ind` of the current line.
  parse_after_mark <- function(ind) {
    ln      <- pos
    content <- substring(lines[ln], ind + 1L)
    rest    <- sub("^.[ \t]*", "", content)
    col     <- ind + nchar(content) - nchar(rest)
    if (nzchar(rest) && !startsWith(rest, "#") &&
        (is_dash(rest) || is_long_key(rest) ||
           (grepl(":", rest, fixed = TRUE) && !is.null(split_key(rest))))) {
      # "- key: value" or "- - item": read it as a block starting at `col`.
      lines[ln]   <<- paste0(strrep(" ", col), rest)
      indents[ln] <<- col
      return(parse_block(col))
    }
    pos <<- pos + 1L
    parse_value(rest, ln, ind, in_seq = TRUE)
  }

  parse_seq <- function(ind) {
    items <- list()
    while (skip_blank()) {
      li <- indent_of(pos)
      if (li < ind) break
      if (li > ind) fail("unexpected indentation")
      content <- substring(lines[pos], ind + 1L)
      if (!is_dash(content)) break
      item <- parse_after_mark(ind)
      items <- c(items, list(item))
    }
    .yaml_simplify(items)
  }

  parse_block <- function(ind) {
    content <- substring(lines[pos], ind + 1L)
    if (is_dash(content)) return(parse_seq(ind))
    if (is_long_key(content) || !is.null(split_key(content))) return(parse_map(ind))
    ln <- pos
    pos <<- pos + 1L
    parse_value(content, ln, ind - 1L, in_seq = TRUE)
  }

  # Document: optional "---" start, one node, optional "..." end.
  skip_blank()
  if (pos <= n && grepl("^---([ \t]|$)", lines[pos])) {
    rest <- sub("^---[ \t]*", "", lines[pos])
    if (nzchar(strip_comment(rest))) fail("content after '---' is not supported")
    pos <- pos + 1L
    skip_blank()
  }
  if (pos > n) return(NULL)
  if (indent_of(pos) != 0L) fail("unexpected indentation")
  out <- parse_block(0L)
  skip_blank()
  if (pos <= n && grepl("^\\.\\.\\.([ \t]|$)", lines[pos])) {
    pos <- pos + 1L
    skip_blank()
  }
  if (pos <= n) fail("unexpected content")
  out
}

.yaml_read <- function(path) {
  .yaml_parse(readLines(path, encoding = "UTF-8", warn = FALSE), label = path)
}
