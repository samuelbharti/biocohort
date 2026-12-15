# Write a cohort as a study YAML file

The inverse of
[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md):
writes the cohort's study metadata, its manifest, its paths, its
registered analysis specs, and its logs to a study YAML file, with the
manifest and the logs as CSV files.

## Usage

``` r
write_study_yaml(
  cohort,
  path,
  manifest = "manifest.csv",
  relative = FALSE,
  env = character()
)
```

## Arguments

- cohort:

  A [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
  object.

- path:

  Output path for the study YAML file.

- manifest:

  Path for the manifest file, resolved relative to `path`'s directory
  unless absolute. Default `"manifest.csv"`.

- relative:

  Logical. When `TRUE`, each entry of `cohort@paths` is written relative
  to the folder of the study file, so the study folder can move to
  another machine. A path on another drive stays absolute. When `FALSE`
  (default), the paths are written as they are stored.

- env:

  Character vector of environment variable names, such as
  `"STUDY_DATA"`. An entry of `cohort@paths` that sits in the folder a
  variable names is written as `${STUDY_DATA}/...`, which
  [`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
  fills in again. A variable that is not set is an error. A relative
  value counts from the folder of the study file, as in
  [`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md).
  The first variable that matches is used, and `relative` applies to the
  paths that match none. Defaults to none.

## Value

`path`, invisibly.

## Details

[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
resolves a relative path against the folder of the study file. A
relative path stored in the cohort is relative to the R working
directory, so write it with `relative = TRUE`, or the study file points
to the wrong place when the two folders differ. To share a study file
between machines whose data sits in different places, name the variable
that holds the data folder in `env`. A path read from
`${STUDY_ROOT}/tables` is then written back the same way.

A cohort has no stored corrections file, so a `corrections:` key is
never written; the manifest written out already reflects any correction
that was applied before the cohort was built.

Each log that has rows is written next to the manifest, as `qc_log.csv`,
`derive_log.csv`, and `corrections_log.csv`, and listed under a `logs:`
key. A time is written in UTC, such as `2026-09-29T21:19:07Z`, and the
cutoffs of a derived column as `young=0|old=40`. A column dictionary
with rows is written the same way, as `dictionary.csv` under a
`dictionary:` key. Text files keep the record readable in a diff and
from other languages.
[`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md)
keeps the same logs in a binary file.

## See also

[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md),
[`write_manifest()`](https://www.samuelbharti.com/biocohort/reference/write_manifest.md)

## Examples

``` r
data(example_cohort)
dir <- tempfile()
dir.create(dir)
write_study_yaml(example_cohort, file.path(dir, "study.yaml"))
cat(readLines(file.path(dir, "study.yaml")), sep = "\n")
#> manifest: manifest.csv
#> study:
#>   study_id: STUDY001
#>   title: Cross-species genomics comparison
#>   description: Example study comparing rat and mouse genomes
#>   hypotheses:
#>   - Orthologous genes show conserved expression patterns
#>   - Species-specific variants drive phenotypic differences
#>   aims:
#>   - Map rat genes to mouse orthologs
#>   - Identify conserved regulatory regions
#>   assays:
#>   - WES
#>   - snRNA-seq
#>   genome_builds:
#>     rat: rn7
#>     mouse: mm10
#>     human: hg38

# Paths inside the study folder are written relative to it.
cohort <- cohort_new(
  subject_tbl = example_cohort@subject_tbl,
  sample_map = example_cohort@sample_map,
  paths = list(results = file.path(dir, "results"))
)
write_study_yaml(cohort, file.path(dir, "study.yaml"), relative = TRUE)
grep("results", readLines(file.path(dir, "study.yaml")), value = TRUE)
#> [1] "  results: results"
```
