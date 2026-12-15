# Read a cohort saved with cohort_save()

Reads the RDS file, checks it is a cohort file, and passes the cohort
through
[`cohort_upgrade()`](https://www.samuelbharti.com/biocohort/reference/cohort_upgrade.md),
so a cohort saved by an older version of the package works with the
installed one. The upgrade checks the cohort with the same rules as
[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md).

## Usage

``` r
cohort_read(path)
```

## Arguments

- path:

  Path to a file written by
  [`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md).

## Value

The [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
object.

## See also

[`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md),
[`cohort_upgrade()`](https://www.samuelbharti.com/biocohort/reference/cohort_upgrade.md)

## Examples

``` r
data(example_cohort)
path <- tempfile(fileext = ".rds")
cohort_save(example_cohort, path)

restored <- cohort_read(path)
identical(subjects(restored), subjects(example_cohort))
#> [1] TRUE
unlink(path)
```
