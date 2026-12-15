# Retrieve an analysis specification from registry

Returns the AnalysisSpec registered in a Cohort under `name`, with all
its properties (`description`, `path_template`, `key_cols`, and the
rest).

## Usage

``` r
analysis_spec(cohort, name)
```

## Arguments

- cohort:

  A Cohort object.

- name:

  Character scalar with the name of the AnalysisSpec to retrieve.

## Value

The AnalysisSpec object if found.

## Details

A name that is not in the registry is an error. The error lists the
names the registry does have.

## See also

[`analysis_register()`](https://www.samuelbharti.com/biocohort/reference/analysis_register.md)
for registering specs,
[`analysis_list()`](https://www.samuelbharti.com/biocohort/reference/analysis_list.md)
for listing all registered specs

## Examples

``` r
study <- study_new(study_id = "STUDY001", title = "My Study")
manifest <- data.frame(
  subject_id = c("S1", "S1", "S2", "S2"),
  species = c("rat", "rat", "rat", "rat"),
  assay = c("wes", "wes", "wes", "wes"),
  sample_id = c("WES_T1", "WES_N1", "WES_T2", "WES_N2"),
  role = c("tumor", "normal", "tumor", "normal")
)
parsed <- validate_manifest(manifest)
cohort <- cohort_new(
  subject_tbl = parsed$subject_tbl,
  sample_map = parsed$sample_map,
  study = study
)

spec <- analysis_spec_new(
  name = "somatic_vars",
  assay = "wes",
  level = "pair",
  format = "tsv",
  reader = "read_tsv",
  key_cols = c("pair_id")
)

cohort_with_spec <- analysis_register(cohort, spec)

retrieved_spec <- analysis_spec(cohort_with_spec, "somatic_vars")
print(retrieved_spec@reader)  # "read_tsv"
#> [1] "read_tsv"
```
