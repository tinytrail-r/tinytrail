## Update

This is an update from 0.2.0 to 0.2.1. The package no longer imports any other
package, and `tinytrail()` records files saved with many more functions and has
a new argument `ignore` (see NEWS.md).

## R CMD check results

Local: Ubuntu 24.04, R 4.3.3, `R CMD check --as-cran`:
0 errors | 0 warnings | 3 notes

The notes come from the local machine, which has restricted internet access:

* the package website in DESCRIPTION could not be reached,
* the suggested package 'arrow' was not installed,
* the current time could not be verified.

GitHub Actions, `R CMD check --as-cran` without the PDF manual:

* macOS (arm64), R 4.6.2: Status OK
* Windows, R 4.6.2: Status OK
* Ubuntu, R 4.6.2: Status OK
* Ubuntu, R 4.5.3: Status OK

TODO before submission: add the result for R-devel.

## Reverse dependencies

There are currently no reverse dependencies on CRAN.
