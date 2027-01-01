## Update

This is an update from 0.2.0 to 0.3.0. The package no longer imports any other
package, and `tinytrail()` records files saved with many more functions and has
a new argument `ignore` (see NEWS.md).

## R CMD check results

Local: Ubuntu 24.04, R 4.3.3, `R CMD check --as-cran`:
0 errors | 0 warnings | 3 notes

The notes come from the local machine, which has restricted internet access:

* the package website in DESCRIPTION could not be reached,
* the suggested package 'arrow' was not installed,
* the current time could not be verified.

TODO before submission: add the results for Mac, Windows and R-devel. These
have not been run yet for 0.3.0.
