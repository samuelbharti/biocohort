# Validate and structure a long-format sample manifest

Validates a tidy, long-format manifest (one row per sample) and
structures it into a subject metadata table and a canonical long-format
sample map. Any organism and any assay (WGS, WES, ATAC-seq, bulk RNA,
single-cell, ...) is a value in the `species` or `assay` column, and a
new assay adds rows to the manifest.

## Usage

``` r
validate_manifest(
  manifest,
  sample_cols = NULL,
  species = NULL,
  allow_duplicates = FALSE,
  missing_is_conflict = FALSE,
  unique_by = "sample_id"
)
```

## Arguments

- manifest:

  A data.frame or tibble in long format, one row per sample. Required
  columns:

  - `subject_id` (character; coerced): subject the sample belongs to.

  - `assay` (character; coerced): assay type, e.g. `"wgs"`, `"wes"`,
    `"atac"`, `"bulk_rna"`, `"scrna"`.

  - `sample_id` (character; coerced): unique sample id.

  Optional sample-level columns:

  - `role` (character): role of the sample within its assay, e.g.
    `"tumor"`, `"normal"`. Defaults to `NA` when absent.

  - A column named in `sample_cols`, or recognized by name (see
    Details).

  Any remaining columns (e.g. `species`, `sex`, `strain`, `genotype`,
  `cohort`, `timepoint`, `notes`) are treated as subject-level metadata,
  coerced to character, and have to agree within a `subject_id` (see
  `missing_is_conflict`).

- sample_cols:

  Optional character vector naming additional columns to keep at the
  sample level (in `sample_map`) instead of treating them as
  subject-level metadata. Use it for a column that varies per sample but
  is not one of the columns `validate_manifest()` already recognizes.

- species:

  Optional character scalar. When `manifest` has no `species` column,
  this value fills one. Ignored when `manifest` already has a `species`
  column. Defaults to `NULL` (no column added).

- allow_duplicates:

  Logical. If `FALSE` (default), a repeated `sample_id` raises an error.
  If `TRUE`, duplicates are kept.

- missing_is_conflict:

  Logical. If `FALSE` (default), a subject whose rows hold a value in
  one row and a missing value in another is not a conflict: the given
  value fills the subject row. If `TRUE`, that is a conflict, as it was
  in biocohort 0.1.1.

- unique_by:

  The columns that identify a sample. `"sample_id"` (default) means a
  sample id is unique across the whole manifest.
  `c("assay", "sample_id")` lets one sample id repeat across assays, for
  example the RNA and the protein sample of one draw, and still rejects
  a repeat inside one assay.

## Value

A list with three elements:

- `subject_tbl`: Tibble with one row per `subject_id` containing the
  subject-level metadata columns, all character.

- `sample_map`: Canonical long-format tibble with columns `subject_id`,
  `assay`, `sample_id`, `role`, and any recognized or declared extra
  sample-level columns, all character.

- `completeness_tbl`: Tibble with one row per `subject_id` x `assay`
  summarizing the number of samples (`n_samples`).

## Details

Every column is coerced to character, so a numeric, logical, or factor
column never reaches
[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md)
in a form that would fail there. Empty strings are treated as missing.
Every sample row needs a non-missing `subject_id`, `assay`, and
`sample_id`.

Beyond the four canonical columns, these names are always kept at the
sample level when present: `specimen_id`, `library_id`, `vendor_id`,
`replicate`, `lane`, `run`, `flowcell`, `strandedness`, `fastq_1`,
`fastq_2`, `bam`, `cram`, `vcf`, `matrix_dir`, `h5`, `qc_status`, and
`qc_reason`. Add any other column that varies per sample with
`sample_cols`; a column that varies within a subject but is not
recognized or declared raises the conflicting-metadata error below.

`species`, when present (in the manifest or filled from the `species`
argument), is lower-cased so that `"Rat"` and `"rat"` are the same
subject-level value. Any species value is allowed.

A subject-level column may be missing in some rows of a subject, for
example when the manifest was stacked from sheets that do not all carry
`sex`. The one given value then fills the subject row. Two different
given values are always a conflict.

`subject_id`, `sample_id`, `assay`, and `role` are kept as written, so a
value with a space at the start or the end, or two values that differ
only by letter case (`"R1"` and `"r1"`, `"WES"` and `"wes"`), are an
error: each spelling would count as a different subject, sample, assay,
or role. Nothing is rewritten, since analysis specs and sample sheet
templates match these values as written.

By default, a `sample_id` that appears twice anywhere in the manifest is
an error, even under two subjects or two assays.
`unique_by = c("assay", "sample_id")` lets it repeat across assays, and
`allow_duplicates = TRUE` turns the check off.

[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
derives pairs of samples, such as tumor and normal, from `sample_map`
when they are needed.

## See also

[`manifest_problems()`](https://www.samuelbharti.com/biocohort/reference/manifest_problems.md)
for every problem as a table,
[`read_manifest_csv()`](https://www.samuelbharti.com/biocohort/reference/read_manifest_csv.md)
for reading a manifest from CSV,
[`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md)
for creating a Cohort from manifest data

## Examples

``` r
manifest <- data.frame(
  subject_id = c("RAT001", "RAT001", "MOUSE1", "HUM01"),
  species = c("rat", "rat", "mouse", "human"),
  assay = c("wes", "wes", "atac", "wgs"),
  sample_id = c("WES_T1", "WES_N1", "ATAC_1", "WGS_T1"),
  role = c("tumor", "normal", NA, "tumor"),
  fastq_1 = c("t1_R1.fq.gz", "n1_R1.fq.gz", "a1_R1.fq.gz", "g1_R1.fq.gz"),
  stringsAsFactors = FALSE
)

parsed <- validate_manifest(manifest)
parsed$subject_tbl
#> # A tibble: 3 × 2
#>   subject_id species
#>   <chr>      <chr>  
#> 1 RAT001     rat    
#> 2 MOUSE1     mouse  
#> 3 HUM01      human  
parsed$sample_map
#> # A tibble: 4 × 5
#>   subject_id assay sample_id role   fastq_1    
#>   <chr>      <chr> <chr>     <chr>  <chr>      
#> 1 RAT001     wes   WES_T1    tumor  t1_R1.fq.gz
#> 2 RAT001     wes   WES_N1    normal n1_R1.fq.gz
#> 3 MOUSE1     atac  ATAC_1    NA     a1_R1.fq.gz
#> 4 HUM01      wgs   WGS_T1    tumor  g1_R1.fq.gz
parsed$completeness_tbl
#> # A tibble: 3 × 3
#>   subject_id assay n_samples
#>   <chr>      <chr>     <int>
#> 1 HUM01      wgs           1
#> 2 MOUSE1     atac          1
#> 3 RAT001     wes           2
```
