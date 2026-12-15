# Build a cohort from a study YAML file

Reads a study, its manifest, its file paths, and its registered analyses
from one YAML file, and returns a ready-to-use
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md).
This turns the handful of calls a study's setup script usually makes
([`study_new()`](https://www.samuelbharti.com/biocohort/reference/study_new.md),
[`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md),
[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md),
one
[`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
per analysis) into one function call and one file to edit.

## Usage

``` r
read_study_yaml(path, strict = TRUE)
```

## Arguments

- path:

  Path to the study YAML file.

- strict:

  Logical. When `TRUE` (default), an unknown top-level key is an error.
  Set `FALSE` to read a `study:` block out of a larger configuration
  file that has other keys of its own.

## Value

A [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
built from the file.

## Details

The file has these top-level keys, all optional except `manifest`:

- `study`: fields for
  [`study_new()`](https://www.samuelbharti.com/biocohort/reference/study_new.md)
  (`study_id`, `title`, `description`, `hypotheses`, `aims`, `assays`,
  `genome_builds`, `tags`, `extra`). Put free-form metadata, such as a
  license or a citation, under `extra`; any other unknown key is an
  error.

- `manifest`: path to the manifest file, read with
  [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md).
  Required. For several files, a list of entries, each with a `path` and
  an optional `assay` that fills the `assay` column of a file that has
  none. The files are stacked as
  [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md)
  stacks them.

- `sample_cols`: extra sample-level columns, passed to
  [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md).

- `species`: fills a `species` column when the manifest has none.

- `unique_by`: passed to
  [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md).
  `[assay, sample_id]` lets a sample id repeat across assays.

- `allow_duplicates`: `true` lets a sample id repeat within an assay, as
  in
  [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md).
  Defaults to `false`.

- `paths`: a map of root name to path, stored as `cohort@paths`.

- `corrections`: path to a corrections file, applied to the manifest
  with
  [`apply_corrections()`](https://www.samuelbharti.com/biocohort/reference/apply_corrections.md)
  before it is validated.

- `analyses`: a list of
  [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
  field sets, one per registered analysis.

- `contrasts`: a list of
  [`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md)
  field sets, one per declared contrast.

- `dictionary`: path to a CSV file with the column dictionary, with the
  columns `column`, `type`, `label`, `unit`, and `values` (see
  [`cohort_dictionary()`](https://www.samuelbharti.com/biocohort/reference/cohort_dictionary.md)).

- `logs`: a map with up to three keys, `qc`, `derive`, and
  `corrections`, each the path of a CSV file that
  [`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
  wrote. They fill
  [`qc_log()`](https://www.samuelbharti.com/biocohort/reference/qc_log.md),
  [`derive_log()`](https://www.samuelbharti.com/biocohort/reference/derive_log.md),
  and
  [`corrections_log()`](https://www.samuelbharti.com/biocohort/reference/corrections_log.md).

Every path (`manifest`, an entry of `paths`, `corrections`,
`dictionary`, an entry of `logs`, and `description_file` in the `study`
block) is resolved relative to the YAML file's own directory unless it
is already absolute. A path can name an environment variable as
`${NAME}`, for example `${STUDY_ROOT}/tables`. The variable is read when
the file is read, and a variable that is not set, or is empty, is an
error. This keeps one study file usable on machines that store the data
in different places.

The corrections log of a `corrections` file is kept in the cohort, after
the corrections log read from `logs`, so
[`corrections_log()`](https://www.samuelbharti.com/biocohort/reference/corrections_log.md)
shows both.

A JSON Schema for the file ships with the package, so a study file can
be checked without R, for example in a commit hook or from Python. Find
it with
`system.file("schema", "study.schema.json", package = "biocohort")`. The
manifest format is described next to it, in `manifest.md`.

## See also

[`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md),
[`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md),
[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md)

## Examples

``` r
dir <- tempfile()
dir.create(dir)
writeLines(
  c(
    "subject_id,species,assay,sample_id,role",
    "R1,rat,wes,T1,tumor",
    "R1,rat,wes,N1,normal"
  ),
  file.path(dir, "manifest.csv")
)
writeLines(
  c(
    "study:",
    "  study_id: PILOT",
    "  title: Example pilot",
    "manifest: manifest.csv"
  ),
  file.path(dir, "study.yaml")
)

cohort <- read_study_yaml(file.path(dir, "study.yaml"))
cohort
#> 
#> ── Cohort: Example pilot 
#> • 1 subject (1 rat)
#> • 2 samples (2 wes)
```
