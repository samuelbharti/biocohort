# cran-comments

## Update

This is biocohort 0.2.0, an update of 0.1.1. It adds features and fixes
bugs; `NEWS.md` lists every change. One fix restores `cohort_read()` for a
cohort saved by 0.1.1, through the new `cohort_upgrade()`.

## R CMD check results

`R CMD check --as-cran --no-manual`, with the CRAN incoming check, the remote
URL check, and the file URI check turned on: 0 errors, 0 warnings, 2 notes.

* The incoming feasibility NOTE lists the ROR link of Posit, as a URL with
  status 429 and as a possibly invalid ROR id. The next section explains it.

* `Found the following files/directories: ''NULL''`. An empty folder named
  `NULL` appears in the check directory on some Windows R installations
  while examples run. The built tarball has no file or folder by that name,
  and the check on Linux does not report it.

## The ROR link in Authors@R

`Authors@R` gives Posit Software, PBC with its ROR id, so the package help
page links to <https://ror.org/03wc8by49>. ror.org answers some scripted
requests with `429 Too Many Requests`, so the URL check can list this link.
0.1.1 was accepted with the same link.

## Notes for the reviewer

* Every exported function has an example except `orthologize()`, a
  deprecated alias that forwards to `translate()` and warns once per
  session. Its help page points to `translate()`.

* `liftover_vcf()` has the one `\dontrun{}`. It calls the CrossMap command
  line tool with a chain file and a reference FASTA, and none of the three
  is on the CRAN machines.

* Examples that need a `Suggests` package check for it with
  `requireNamespace()`, or with `Sys.which()` for CrossMap. Every function
  that uses a `Suggests` package checks for it first and errors with an
  install hint, and every test that needs one calls
  `skip_if_not_installed()`.

* Examples and tests write only under `tempdir()`. The `read_dotenv()`
  example sets two environment variables and unsets them before it ends.

## Test environments

* Local: Windows 11, R 4.6.1, x86_64.

## Reverse dependencies

biocohort has no reverse dependencies on CRAN.
