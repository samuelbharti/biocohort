# S7 Cohort class

An S7 class that keeps the subjects and samples of a study in one
object. A Cohort holds a subject table, a long-format sample map, an
optional Study, file paths, analysis tables, and a registry of analysis
specs.

## Usage

``` r
Cohort(
  study = NULL,
  subject_tbl = tibble::tibble(subject_id = character(), species = character()),
  sample_map = tibble::tibble(subject_id = character(), assay = character(), sample_id =
    character(), role = character()),
  paths = list(),
  analyses = list(),
  registry = list(),
  cache = list(),
  qc = tibble::tibble(scope = character(), id = character(), action = character(), reason
    = character(), previous_status = character(), timestamp = as.POSIXct(character())),
  derived = tibble::tibble(name = character(), from = character(), level = character(),
    cutoffs = list(), n_derived = integer(), n_na = integer(), timestamp =
    as.POSIXct(character())),
  corrections = empty_corrections_log(),
  dictionary = .empty_dictionary(),
  contrasts = list()
)
```

## Arguments

- study:

  A Study object with project-level context, or NULL.

- subject_tbl:

  A data frame with one row per subject. Required columns: `subject_id`
  and `species`, both character. Common optional columns: `sex`,
  `strain`, `genotype`, `cohort`, `timepoint`, `notes`. Checked by
  [`validate_cohort()`](https://www.samuelbharti.com/biocohort/reference/validate_cohort.md).
  Defaults to an empty table with the two required columns.

- sample_map:

  A long-format data frame with one row per sample. Required columns:
  `subject_id`, `assay`, `sample_id`, `role`, all character. A new assay
  is a new row, never a new column. Checked by
  [`validate_cohort()`](https://www.samuelbharti.com/biocohort/reference/validate_cohort.md).
  Defaults to an empty table with the four required columns.

- paths:

  Named list of file paths to data files or result folders. Defaults to
  an empty list.

- analyses:

  Named list of analysis tables or other data objects. Defaults to an
  empty list.

- registry:

  Named list of AnalysisSpec objects. Names match `spec@name`. Defaults
  to an empty list.

- cache:

  Named list used to memoize loaded analysis data. Cleared by
  [`cohort_filter()`](https://www.samuelbharti.com/biocohort/reference/cohort_filter.md)
  on every structural change, since it holds state that can always be
  recomputed. Defaults to an empty list.

- qc:

  The QC log, a tibble recording every
  [`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
  call (columns `scope`, `id`, `action`, `reason`, `previous_status`,
  `timestamp`). Unlike `cache`, this is a durable record and is not
  cleared by
  [`cohort_filter()`](https://www.samuelbharti.com/biocohort/reference/cohort_filter.md).
  Defaults to an empty table.

- derived:

  The derive log, a tibble recording every
  [`cohort_derive()`](https://www.samuelbharti.com/biocohort/reference/cohort_derive.md)
  call (columns `name`, `from`, `level`, `cutoffs`, `n_derived`, `n_na`,
  `timestamp`). Durable in the same way as `qc`. Defaults to an empty
  table.

- corrections:

  The corrections log of the manifest the cohort was built from, in the
  shape
  [`corrections_log()`](https://www.samuelbharti.com/biocohort/reference/corrections_log.md)
  returns. Durable in the same way as `qc`. Defaults to an empty table.

- dictionary:

  A tibble describing columns of `subject_tbl` and `sample_map`:
  `column`, `type`, `label`, `unit`, and `values`. See
  [`cohort_dictionary()`](https://www.samuelbharti.com/biocohort/reference/cohort_dictionary.md).
  Defaults to an empty table.

- contrasts:

  Named list of
  [Contrast](https://www.samuelbharti.com/biocohort/reference/Contrast.md)
  objects, the comparisons the study declared. Names match
  `contrast@id`. See
  [`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md).
  Defaults to an empty list.

## Value

A `Cohort` object with the given properties.

## Details

Use
[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md)
to build a Cohort. It checks the input types, converts both tables to
tibbles, and runs
[`validate_cohort()`](https://www.samuelbharti.com/biocohort/reference/validate_cohort.md).
Construction itself also checks `subject_tbl` and `sample_map` with the
same rules, so building a `Cohort` any other way still enforces the
required columns.

Subjects live only in `subject_tbl`. Use
[`subject()`](https://www.samuelbharti.com/biocohort/reference/cohort-subject.md)
to read one row as a
[Subject](https://www.samuelbharti.com/biocohort/reference/Subject.md)
object.

Access properties with the `@` operator:

    cohort@study         # Study object or NULL
    cohort@subject_tbl   # Subject metadata table
    cohort@sample_map    # Sample mapping table
    cohort@paths         # File paths
    cohort@analyses      # Stored analysis results
    cohort@registry      # Named list of AnalysisSpec objects
    cohort@cache         # Memoization cache
    cohort@qc            # QC log
    cohort@derived       # Derive log
    cohort@corrections   # Corrections log
    cohort@dictionary    # Column types, labels, units, and allowed values
    cohort@contrasts     # Declared contrasts

## See also

[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md)
for object construction,
[`subject()`](https://www.samuelbharti.com/biocohort/reference/cohort-subject.md)
for reading one subject,
[`validate_cohort()`](https://www.samuelbharti.com/biocohort/reference/validate_cohort.md)
for validation details,
[`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
for manifest preparation,
[`read_manifest_csv()`](https://www.samuelbharti.com/biocohort/reference/read_manifest_csv.md)
for loading manifest from file,
[`analysis_register()`](https://www.samuelbharti.com/biocohort/reference/analysis_register.md)
for registering analyses

## Examples

``` r
# An empty cohort has the required columns and nothing else.
empty <- Cohort()
empty@subject_tbl
#> # A tibble: 0 × 2
#> # ℹ 2 variables: subject_id <chr>, species <chr>
empty@sample_map
#> # A tibble: 0 × 4
#> # ℹ 4 variables: subject_id <chr>, assay <chr>, sample_id <chr>, role <chr>

# The raw constructor runs the same checks as cohort_new().
cohort <- Cohort(
  subject_tbl = data.frame(subject_id = "R1", species = "rat"),
  sample_map = data.frame(
    subject_id = "R1", assay = "wes", sample_id = "T1", role = "tumor"
  )
)
cohort
#> 
#> ── Cohort 
#> • 1 subject (1 rat)
#> • 1 sample (1 wes)
```
