# Create an AnalysisSpec object

Builds an
[AnalysisSpec](https://www.samuelbharti.com/biocohort/reference/AnalysisSpec.md):
where one analysis writes its files (one per subject, sample, pair, or
contrast, or one for the whole cohort) and how to read them back. Checks
the fields and fills `format`, `reader`, and `key_cols` with defaults
when they are not given.

## Usage

``` r
analysis_spec_new(
  name,
  assay,
  level,
  format = NA_character_,
  description = NA_character_,
  path_template = NA_character_,
  root_key = NA_character_,
  reader = NA_character_,
  key_cols = NULL,
  feature_type = NA_character_,
  gene_col = NA_character_,
  id_type = NA_character_,
  role_a = "tumor",
  role_b = "normal",
  pair_sep = "__",
  extra = list(),
  tumor_role = NULL,
  normal_role = NULL
)
```

## Arguments

- name:

  Character scalar with the analysis name, at least one character long.
  It is the key in the cohort registry.

- assay:

  Character scalar for the assay label, spelled as in the cohort's
  `sample_map` (e.g., "wes", "wgs", "scrna"). Required. Subject, sample,
  and pair units are enumerated from the samples with this assay.

- level:

  Character scalar for the granularity at which the analysis produces
  results. One of `"subject"` (one result per subject), `"sample"` (one
  result per sample of `assay`), `"pair"` (one result per pair of
  samples, see
  [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)),
  `"contrast"` (one result per registered contrast, see
  [`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md)),
  or `"cohort"` (a single result for the whole cohort). Required.

- format:

  Character scalar for file format (e.g., "rds", "tsv", "txt").
  Optional. Defaults to the extension of `path_template`, or NA when
  there is no template.

- description:

  Character scalar for human-readable description. Optional, defaults to
  NA.

- path_template:

  Character scalar for templated file path. Supports tokens: `{root}`
  (from `root_key`), `{subject_id}`, the sample tokens `{sample_id}` and
  `{role}`, and the pair tokens `{sample_id_a}`, `{sample_id_b}`,
  `{pair_id}` (from
  [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)),
  and the contrast token `{contrast_id}`. Optional, defaults to NA.

- root_key:

  Character scalar for key in cohort@paths to use as `{root}`. Optional,
  defaults to NA.

- reader:

  Character scalar for reader function name (e.g., "readr::read_tsv",
  "read.csv"). Optional. Defaults by `format`: "csv" to
  "readr::read_csv", "tsv" and "txt" to "readr::read_tsv", "rds" to
  "readRDS", "parquet" to "arrow::read_parquet", and "parquet_dataset"
  (a folder of parquet files) to "arrow::open_dataset". NA for any other
  format. A template with no file extension gets no format, so set
  `format = "parquet_dataset"` for a folder.
  [`load_analysis()`](https://www.samuelbharti.com/biocohort/reference/load_analysis.md)
  errors when neither the spec nor its `reader` argument names a reader.

- key_cols:

  Character vector of column names that the loaded table needs to have.
  Optional. Defaults by `level`: `"subject_id"` for subject,
  `c("subject_id", "sample_id")` for sample,
  `c("subject_id", "pair_id")` for pair, `"contrast_id"` for contrast,
  and none for cohort. Every level but cohort needs at least one key
  column.

- feature_type:

  Optional character scalar declaring how this analysis's features are
  translated across species by
  [`translate()`](https://www.samuelbharti.com/biocohort/reference/translate.md).
  One of `"interval"` (coordinate features, translated by liftover) or
  `"gene"` (gene-level features, translated by ortholog mapping).
  Defaults to NA (analysis is skipped by cohort-level translation).

- gene_col:

  Optional character scalar naming the gene id column, used when
  `feature_type = "gene"`. Defaults to NA (treated as `"gene"`).

- id_type:

  Optional gene id type for `feature_type = "gene"`: one of `"symbol"`,
  `"entrez"`, `"ensembl"`. Defaults to NA (treated as `"symbol"`).

- role_a:

  Character scalar naming the sample role on the first side of a pair,
  such as the tumor or the case. Passed to
  [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
  for `level = "pair"`. Default `"tumor"`.

- role_b:

  Character scalar naming the sample role on the second side of a pair,
  such as the normal or the control. Passed to
  [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
  for `level = "pair"`. Default `"normal"`.

- pair_sep:

  Character scalar placed between the two sample ids in `pair_id`.
  Passed to
  [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
  for `level = "pair"`. Default `"__"`.

- extra:

  A named list of free-form metadata, such as a license or a citation.
  The package stores it and never reads it. Defaults to an empty list.

- tumor_role, normal_role:

  Deprecated names of `role_a` and `role_b`. They still work in this
  release, with a warning.

## Value

An AnalysisSpec object with validated fields.

## Details

This constructor validates that:

- `name` and `assay` are non-empty strings

- `level` is one of: "subject", "sample", "pair", "contrast", "cohort"

- `format` and `reader`, if given, are non-empty strings

- `key_cols` is a character vector, non-empty for every level but cohort

- `feature_type`, if given, is one of "interval" or "gene"

- `id_type`, if given, is one of "symbol", "entrez", "ensembl"

- `role_a`, `role_b`, and `pair_sep` are non-empty strings

## See also

[AnalysisSpec](https://www.samuelbharti.com/biocohort/reference/AnalysisSpec.md)
for class documentation,
[`analysis_register()`](https://www.samuelbharti.com/biocohort/reference/analysis_register.md)
for registering in a Cohort

## Examples

``` r
# A pair-level somatic variant spec. format, reader, and key_cols come
# from the template extension and the level.
spec_sv <- analysis_spec_new(
  name = "somatic_vars",
  assay = "wes",
  level = "pair",
  description = "Somatic variants in tumor-normal pairs",
  path_template = "{root}/somatic/{pair_id}.variants.tsv",
  root_key = "wes_root"
)
spec_sv@format
#> [1] "tsv"
spec_sv@reader
#> [1] "readr::read_tsv"
spec_sv@key_cols
#> [1] "subject_id" "pair_id"   

# A subject-level gene expression spec with an explicit reader.
spec_expr <- analysis_spec_new(
  name = "gene_expression",
  assay = "scrna",
  level = "subject",
  format = "rds",
  description = "Gene expression by subject",
  path_template = "{root}/{subject_id}/expr.rds",
  root_key = "scrna_root",
  reader = "readRDS",
  key_cols = c("subject_id", "gene")
)

# A pair spec for a sample map that labels roles case and control.
spec_cc <- analysis_spec_new(
  name = "case_control",
  assay = "wgs",
  level = "pair",
  path_template = "{root}/{pair_id}.csv",
  root_key = "wgs_root",
  role_a = "case",
  role_b = "control",
  pair_sep = "_vs_"
)
```
