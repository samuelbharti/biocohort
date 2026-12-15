# cran-comments

## Update

This is biocohort 0.2.0, an update of 0.1.1. `NEWS.md` lists each change.
One fix restores `cohort_read()` for a cohort saved by 0.1.1. The fix uses
the new function `cohort_upgrade()`.

## R CMD check results

The local check ran `R CMD check --as-cran --no-manual` with the CRAN
incoming check, the remote URL check, and the file URI check turned on. It
gave 0 errors, 0 warnings, and 2 notes.

* The incoming feasibility note is about the ROR id of Posit Software, PBC
  in `Authors@R`, which `?biocohort` shows as a link to
  <https://ror.org/03wc8by49>. ror.org answers some automated requests with
  status 429 (Too Many Requests). When that happens, the URL check lists the
  link and calls the ROR id possibly invalid. CRAN accepted 0.1.1 with the
  same link and the same id.

* The check lists an empty folder named `NULL` in the check directory. This
  note comes only from the local check on Windows 11. The built tarball has
  no file or folder with that name, and the checks on GitHub Actions do not
  list it.

## Notes for the reviewer

* Every exported function has an example except `orthologize()`. That
  function is a deprecated alias. It calls `translate()` and gives a warning
  once per session. Its help page points to `translate()`.

* `liftover_vcf()` has the only `\dontrun{}`. The function calls the
  CrossMap command line tool with a chain file and a reference FASTA file.
  None of the three is on the CRAN machines.

* An example that needs a `Suggests` package checks for it with
  `requireNamespace()`, or with `Sys.which()` for CrossMap. A function that
  uses a `Suggests` package checks for it first. If the package is missing,
  the function stops with an install hint. A test that needs a `Suggests`
  package calls `skip_if_not_installed()`.

* The `read_dotenv()` example sets two environment variables and removes
  them before it ends.

## Test environments

* Local: Windows 11, R 4.6.1.
* GitHub Actions, `R CMD check --as-cran`: Windows Server 2022, Ubuntu
  26.04, and macOS, with R 4.6.2. The status is OK on each.

## Reverse dependencies

biocohort has no reverse dependencies on CRAN.
