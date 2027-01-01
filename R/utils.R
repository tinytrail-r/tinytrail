# Utilities and package-level constants

`%||%` <- function(x, y) if (is.null(x)) y else x

# Version from DESCRIPTION, so it can't fall out of date
.tinytrail_version <- function() unname(getNamespaceVersion("tinytrail"))

.TINYTRAIL_DOCS     <- "https://tinytrail-r.github.io/tinytrail/"
.ROOT_SEARCH_DEPTH  <- 20L  # max directory levels to walk up in .find_root()
.DICT_SAMPLE_N      <- 5L   # number of sample values captured per column
.TIP_FREQUENCY      <- 20L  # show startup tip on 1-in-N runs
.SENSITIVITY_PREFIX <- "sensitivity_"  # output filename prefix that sorts last
.REGISTRY_FILENAME  <- "_tinytrail.yaml"
.KEY_ORDER          <- c("description", "data_source", "first_run",
                         "latest_run", "script_runtime", "n_outputs", "outputs")

# Start time of each script, set by tinytrail(), read by tinytrail_the_end()
.runtime_starts <- new.env(parent = emptyenv())
