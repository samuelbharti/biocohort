# Load an analysis's feature table from disk

Resolves an
[AnalysisSpec](https://www.samuelbharti.com/biocohort/reference/AnalysisSpec.md)'s
`path_template` for each unit implied by its `level` (one file per
subject, sample, pair, or contrast, or one for the whole cohort), reads
the existing files with the spec's `reader`, and row-binds them into a
single feature table annotated with provenance keys (`subject_id` with
`sample_id` or `pair_id`, or `contrast_id`).

## Usage

``` r
load_analysis(cohort, spec, reader = NULL, checksum = FALSE, lazy = FALSE)
```

## Arguments

- cohort:

  A [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
  providing `paths` (for `{root}`), subjects, the sample map (for
  subject, sample, and pair enumeration), and the registered contrasts
  (for contrast enumeration).

- spec:

  An
  [AnalysisSpec](https://www.samuelbharti.com/biocohort/reference/AnalysisSpec.md)
  or the name of one registered in `cohort`.

- reader:

  Optional reader override: a function, or a `"fun"`/`"pkg::fun"` name.
  Defaults to the spec's `reader`.

- checksum:

  Logical. When `TRUE`, the `sha256` column of `files` holds the SHA-256
  checksum of each file. Default `FALSE`, since a checksum reads every
  byte.

- lazy:

  Logical. When `TRUE`, the reader's object is returned as it is, for
  example an arrow Dataset from
  [`arrow::open_dataset()`](https://arrow.apache.org/docs/r/reference/open_dataset.html),
  and no row is read. Only a spec with `level = "cohort"` can load
  lazily. Default `FALSE`.

## Value

A list with:

- `data`: a tibble of all loaded rows (empty if no files were found),
  with provenance key columns added. With `lazy = TRUE`, the reader's
  object, or `NULL` when the path does not exist.

- `files`: a tibble with one row per unit: its keys, the resolved
  `path`, whether it `exists`, its `size` in bytes, its `modified` time,
  and its `sha256` checksum (`NA` unless `checksum = TRUE`). A missing
  file has `NA` in the last three. A folder has the total size and the
  latest modified time of the files in it, and no checksum.

## Details

Units follow the spec's `assay`. A subject-level spec enumerates only
the subjects with at least one sample of that assay. A sample-level spec
enumerates every sample of that assay in `sample_map`, so a sample
removed by
[`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
gives no unit and a flagged sample still does. A pair-level spec calls
[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
with the spec's `assay`, `role_a`, `role_b`, and `pair_sep`. A
contrast-level spec has one unit per contrast registered in the cohort.
When no subject, sample, pair, or contrast matches, the function warns
and returns empty tables. Two units that resolve to the same file are an
error, since the file would be read once per unit under different keys.

Path tokens supported: `{root}` (from `cohort@paths[[root_key]]`),
`{subject_id}`, for sample-level specs `{sample_id}` and `{role}` (only
when the sample has a role), for pair-level specs `{sample_id_a}`,
`{sample_id_b}`, `{pair_id}` (derived via
[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)),
and for contrast-level specs `{contrast_id}`. The old tokens
`{tumor_sample_id}` and `{normal_sample_id}` still work. Missing files
are skipped (with a warning) and recorded in `files`, so loading is
never silently partial.

The unit keys are written into every loaded row. When a file already has
a key column, such as its own `sample_id`, and a value differs from the
unit key, the file's values are kept in `file_sample_id` (and so on) and
the function warns.

The reader comes from the `reader` argument, else from the spec. The
function errors when neither names one. After each file is read, the
function checks that the table has the spec's `key_cols` (the provenance
keys count), and errors naming any missing column.

A table larger than memory, such as variant calls kept as a parquet
folder, can load lazily. With `lazy = TRUE` and
`format = "parquet_dataset"`, the data is an arrow Dataset: `key_cols`
are checked against its column names and nothing is read until
[`dplyr::collect()`](https://dplyr.tidyverse.org/reference/compute.html).
[`cohort_filter()`](https://www.samuelbharti.com/biocohort/reference/cohort_filter.md)
filters a lazy arrow table by `subject_id` and it stays lazy. A lazy
table holds a handle to files on disk, so it does not survive
[`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md).
Files per subject, sample, pair, or contrast cannot load lazily, because
each file would need its key columns added without a read.

## See also

[`load_analyses()`](https://www.samuelbharti.com/biocohort/reference/load_analyses.md),
[`translate()`](https://www.samuelbharti.com/biocohort/reference/translate.md)

## Examples

``` r
# Write a per-subject CSV, then load it.
dir <- tempfile()
dir.create(dir)
write.csv(
  data.frame(gene = "TP53", value = 1), file.path(dir, "S1.csv"),
  row.names = FALSE
)

manifest <- data.frame(
  subject_id = "S1", species = "human", assay = "rna", sample_id = "x"
)
parsed <- validate_manifest(manifest)
cohort <- cohort_new(
  subject_tbl = parsed$subject_tbl, sample_map = parsed$sample_map,
  paths = list(rna_root = dir)
)

# format, reader, and key_cols come from the template and the level.
spec <- analysis_spec_new(
  name = "expr", assay = "rna", level = "subject",
  path_template = "{root}/{subject_id}.csv", root_key = "rna_root",
  feature_type = "gene"
)
loaded <- load_analysis(cohort, spec)
loaded$data
#> # A tibble: 1 × 3
#>   gene  value subject_id
#>   <chr> <dbl> <chr>     
#> 1 TP53      1 S1        
loaded$files
#> # A tibble: 1 × 6
#>   subject_id path                        exists  size modified            sha256
#>   <chr>      <chr>                       <lgl>  <dbl> <dttm>              <chr> 
#> 1 S1         /tmp/RtmpinfWtK/file1bef54… TRUE      24 2026-12-15 11:25:09 NA    
```
