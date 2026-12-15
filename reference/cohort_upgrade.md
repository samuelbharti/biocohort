# Upgrade a cohort made by an older version of biocohort

Rebuilds a
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
with the classes of the installed version. A saved cohort keeps the
class definitions of the version that made it, so a property added since
then cannot be read and gives the error "Property not found". This
happens to a cohort read with
[`readRDS()`](https://rdrr.io/r/base/readRDS.html) or
[`load()`](https://rdrr.io/r/base/load.html), and to one kept in a
targets store.
[`cohort_read()`](https://www.samuelbharti.com/biocohort/reference/cohort_read.md)
upgrades a cohort on its own.

## Usage

``` r
cohort_upgrade(cohort)
```

## Arguments

- cohort:

  A [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
  object made by any version of biocohort.

## Value

A [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
object of the installed version, checked with the same rules as
[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md).

## Details

Every stored property keeps its value, and a property the older version
did not have gets its default. The study, the analysis specs, and the
contrasts are rebuilt the same way. Two names from biocohort 0.1.x are
moved:

- The pair roles of an analysis spec, `tumor_role` and `normal_role`,
  become `role_a` and `role_b`.

- A subject QC flag, `qc_status` and `qc_reason` in `subject_tbl`,
  becomes `subject_qc_status` and `subject_qc_reason`, the names
  [`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
  uses now.

A cohort made by the installed version comes back with the same values.

## See also

[`cohort_read()`](https://www.samuelbharti.com/biocohort/reference/cohort_read.md),
[`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md)

## Examples

``` r
data(example_cohort)
path <- tempfile(fileext = ".rds")
saveRDS(example_cohort, path)

cohort <- cohort_upgrade(readRDS(path))
cohort
#> 
#> ── Cohort: Cross-species genomics comparison 
#> • 4 subjects (2 mouse, 2 rat)
#> • 12 samples (8 wes, 4 scrna)
#> ℹ Extra sample columns: fastq_1, fastq_2
unlink(path)
```
