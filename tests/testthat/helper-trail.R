# Reads a trail file with tinytrail's own reader. When the yaml package is
# installed, also checks that yaml::read_yaml() reads the file the same way.
read_trail <- function(path = "_tinytrail.yaml") {
  ours <- .yaml_read(path)
  if (requireNamespace("yaml", quietly = TRUE)) {
    testthat::expect_identical(ours, yaml::read_yaml(path))
  }
  ours
}
