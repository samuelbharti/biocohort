# List every problem in a manifest as a table

Runs the checks of
[`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
and returns every problem it finds as one row, where
[`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
stops at the first kind of problem and shows at most five ids. Use it to
fix a large manifest in one pass, or from a program that needs to know
which subject, sample, or column is wrong.

## Usage

``` r
manifest_problems(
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
  is not one of the columns
  [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
  already recognizes.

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

A tibble with one row per problem and the columns:

- `check`: the kind of problem, one of `"missing_column"`,
  `"missing_key"`, `"space"`, `"case"`, `"subject_conflict"`, and
  `"duplicate_sample"`.

- `row`: the manifest row, for a problem that belongs to one row.

- `subject_id`, `sample_id`: the ids involved, when known.

- `column`: the manifest column involved.

- `detail`: the values involved, in words.

No rows when the manifest passes.

## Details

A missing required column stops the other checks, since they need that
column. Rows with a missing `subject_id`, `assay`, or `sample_id` are
reported and then left out of the conflict and duplicate checks.

## See also

[`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)

## Examples

``` r
manifest <- data.frame(
  subject_id = c("R1", "R1", "R2"), species = "human",
  sex = c("F", "M", "M"), assay = "wes",
  sample_id = c("A1", "A2", "A2")
)
manifest_problems(manifest)
#> # A tibble: 2 × 6
#>   check              row subject_id sample_id column    detail                 
#>   <chr>            <int> <chr>      <chr>     <chr>     <chr>                  
#> 1 subject_conflict    NA R1         NA        sex       values: F / M          
#> 2 duplicate_sample    NA R1, R2     A2        sample_id repeats under sample_id
```
