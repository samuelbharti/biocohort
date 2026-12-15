# S7 AnalysisSpec class

An S7 class that records where one analysis writes its files (one per
subject, sample, pair, or contrast, or one for the whole cohort) and how
to read them back. A
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
keeps its specs in `cohort@registry`.

## Usage

``` r
AnalysisSpec(
  name = character(0),
  assay = character(0),
  level = character(0),
  format = NA_character_,
  description = NA_character_,
  path_template = NA_character_,
  root_key = NA_character_,
  reader = NA_character_,
  key_cols = character(0),
  feature_type = NA_character_,
  gene_col = NA_character_,
  id_type = NA_character_,
  role_a = "tumor",
  role_b = "normal",
  pair_sep = "__",
  extra = list()
)
```

## Arguments

- name:

  Character scalar for unique analysis name (key in registry).

- assay:

  Character scalar for the assay label, spelled as in the cohort's
  `sample_map` (e.g., "wes", "wgs", "scrna"). Required.

- level:

  Character scalar for the granularity at which the analysis produces
  results. One of:

  - `"subject"`: one result per subject.

  - `"sample"`: one result per sample of the spec's assay.

  - `"pair"`: one result per pair of samples (tumor and normal, case and
    control, or any two roles), as derived by
    [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
    from the cohort's `sample_map`.

  - `"contrast"`: one result per contrast registered in the cohort (see
    [`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md)).

  - `"cohort"`: a single result for the whole cohort.

  Required.

- format:

  Character scalar for file format (e.g., "rds", "tsv", "txt").
  Optional.
  [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
  fills it from the `path_template` extension. NA when unknown.

- description:

  Character scalar for human-readable description of the analysis.
  Defaults to NA.

- path_template:

  Character scalar for templated path to analysis output. Supports
  substitution tokens: `{root}` (from `root_key`), `{subject_id}`, the
  sample tokens `{sample_id}` and `{role}` (for `level = "sample"`), the
  pair tokens `{sample_id_a}`, `{sample_id_b}`, `{pair_id}` (the latter
  three supplied by
  [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
  for `level = "pair"`), and the contrast token `{contrast_id}` (for
  `level = "contrast"`). The old pair tokens `{tumor_sample_id}` and
  `{normal_sample_id}` still work in this release. Defaults to NA.

- root_key:

  Character scalar for key in cohort@paths list to use as the `{root}`
  template value (e.g., "msi_root", "sig_root", "wes_root"). Defaults to
  NA.

- reader:

  Character scalar for function name to read files matching this spec
  (e.g., "readr::read_tsv", "read.csv"). Optional.
  [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
  fills it from `format`. NA when unknown.

- key_cols:

  Character vector of column names that the loaded analysis table needs
  to have.
  [`load_analysis()`](https://www.samuelbharti.com/biocohort/reference/load_analysis.md)
  checks them after reading. Optional.
  [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
  fills it by `level`.

- feature_type:

  Character scalar declaring how this analysis's features translate
  across species in
  [`translate()`](https://www.samuelbharti.com/biocohort/reference/translate.md):
  `"interval"` (liftover) or `"gene"` (ortholog mapping). Defaults to
  NA.

- gene_col:

  Character scalar naming the gene id column for
  `feature_type = "gene"`. Defaults to NA.

- id_type:

  Gene id type for `feature_type = "gene"`: `"symbol"`, `"entrez"`, or
  `"ensembl"`. Defaults to NA.

- role_a:

  Character scalar naming the sample role on the first side of a pair.
  Used for `level = "pair"`. Default `"tumor"`.

- role_b:

  Character scalar naming the sample role on the second side of a pair.
  Used for `level = "pair"`. Default `"normal"`.

- pair_sep:

  Character scalar placed between the two sample ids when
  [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
  builds `pair_id`. Used for `level = "pair"`. Default `"__"`.

- extra:

  A named list of free-form metadata, such as a license or a citation.
  The package stores it and never reads it. Defaults to an empty list.

## Value

An `AnalysisSpec` object with the given properties.

## Details

Use
[`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
to construct AnalysisSpec objects with immediate validation.
AnalysisSpec objects are typically registered in a Cohort via
[`analysis_register()`](https://www.samuelbharti.com/biocohort/reference/analysis_register.md).

Access properties via the `@` operator:

    spec@name
    spec@assay
    spec@level
    spec@format
    spec@description
    spec@path_template
    spec@root_key
    spec@reader
    spec@key_cols
    spec@role_a
    spec@role_b
    spec@pair_sep
    spec@extra

## See also

[`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
for object construction,
[`analysis_register()`](https://www.samuelbharti.com/biocohort/reference/analysis_register.md)
for registering specs in a Cohort

## Examples

``` r
# The raw constructor. analysis_spec_new() fills format, reader, and
# key_cols in from the path template and the level; this does not.
spec <- AnalysisSpec(
  name = "somatic_vars", assay = "wes", level = "pair",
  format = "tsv", reader = "readr::read_tsv",
  key_cols = c("subject_id", "pair_id")
)
spec@level
#> [1] "pair"
spec@key_cols
#> [1] "subject_id" "pair_id"   
```
