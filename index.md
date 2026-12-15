# biocohort

biocohort keeps the subjects, samples, and analysis outputs of a study
in one validated object. Species and assay are ordinary values in the
data, so the same functions work for any organism and any omics assay.

Bioconductor’s `MultiAssayExperiment` lines up data that is already
loaded. biocohort works one step earlier, before anything is loaded: the
manifest, the file paths, the sample sheet, and the record of each
manual fix.

## Installation

From CRAN:

``` r

install.packages("biocohort")
```

The development version, from GitHub:

``` r

pak::pak("samuelbharti/biocohort/pkg-r")
```

or from r-universe:

``` r

install.packages("biocohort", repos = "https://samuelbharti.r-universe.dev")
```

## Quick start

A manifest is one long-format table, one row per sample. Four columns
give the study its structure: `subject_id`, `assay`, `sample_id`, and
`role`. Every other column is metadata.

``` csv
subject_id,species,genotype,assay,sample_id,role
R1,rat,WT,wes,T1,tumor
R1,rat,WT,wes,N1,normal
R2,rat,KO,wes,T2,tumor
R2,rat,KO,wes,N2,normal
```

``` r

library(biocohort)

parsed <- read_manifest("manifest.csv")
cohort <- cohort_new(parsed$subject_tbl, parsed$sample_map)
cohort
#> ── Cohort
#> • 2 subjects (2 rat)
#> • 4 samples (4 wes)

subjects(cohort)
samples(cohort, assay = "wes")
completeness(cohort, wide = TRUE)
```

Some studies keep one row per subject, with one id column per assay.
[`manifest_from_wide()`](https://www.samuelbharti.com/biocohort/reference/manifest_from_wide.md)
turns that into the long form first:

``` r

id_cols <- data.frame(
  column = c("wes_tumor_id", "wes_normal_id"),
  assay = c("wes", "wes"),
  role = c("tumor", "normal")
)
long <- manifest_from_wide(wide_table, id_cols)
```

## Functions

| Task | Functions |
|----|----|
| Read and check a manifest | [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md) reads CSV, TSV, or Excel as text, so `007` keeps its leading zero, and stacks several files into one. [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md) splits subject columns from sample columns. [`manifest_problems()`](https://www.samuelbharti.com/biocohort/reference/manifest_problems.md) lists every problem as a table. |
| Build and read a cohort | [`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md), [`subjects()`](https://www.samuelbharti.com/biocohort/reference/subjects.md), [`samples()`](https://www.samuelbharti.com/biocohort/reference/samples.md), [`completeness()`](https://www.samuelbharti.com/biocohort/reference/completeness.md), [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md). Each accessor returns a tibble. |
| Subset and combine | [`cohort_filter()`](https://www.samuelbharti.com/biocohort/reference/cohort_filter.md) keeps a subset and every table in step. [`cohort_bind()`](https://www.samuelbharti.com/biocohort/reference/cohort_bind.md) combines two or more cohorts. |
| Quality control | [`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md) flags or drops subjects or samples with a reason, and [`qc_log()`](https://www.samuelbharti.com/biocohort/reference/qc_log.md) lists each call. |
| Groups and contrasts | [`cohort_groups()`](https://www.samuelbharti.com/biocohort/reference/cohort_groups.md) and [`cohort_contrasts()`](https://www.samuelbharti.com/biocohort/reference/cohort_contrasts.md) list groups and every pairwise comparison. [`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md) and [`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md) keep the comparisons a study declared. |
| Derived columns | [`cohort_derive()`](https://www.samuelbharti.com/biocohort/reference/cohort_derive.md) bins a numeric column at named cutoffs and records the cutoffs in the derive log, which [`derive_log()`](https://www.samuelbharti.com/biocohort/reference/derive_log.md) returns. |
| Column types | A column dictionary, set in [`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md) and read with [`cohort_dictionary()`](https://www.samuelbharti.com/biocohort/reference/cohort_dictionary.md), gives a column a type, label, unit, and allowed values. |
| Manual fixes | [`apply_corrections()`](https://www.samuelbharti.com/biocohort/reference/apply_corrections.md) applies a table of overrides, each with a reason, and [`corrections_log()`](https://www.samuelbharti.com/biocohort/reference/corrections_log.md) lists what changed. |
| Pipeline input | [`sample_sheet()`](https://www.samuelbharti.com/biocohort/reference/sample_sheet.md) writes the sample sheet a pipeline reads, and [`check_paths()`](https://www.samuelbharti.com/biocohort/reference/check_paths.md) checks that its files exist. |
| Analysis outputs | [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md) describes where an analysis writes one file per subject, sample, pair, contrast, or the whole cohort. [`load_analyses()`](https://www.samuelbharti.com/biocohort/reference/load_analyses.md) reads them back, and [`analysis_files()`](https://www.samuelbharti.com/biocohort/reference/analysis_files.md) lists each file with its size and modified time. |
| Other analysis objects | [`as_coldata()`](https://www.samuelbharti.com/biocohort/reference/as_coldata.md) and [`join_metadata()`](https://www.samuelbharti.com/biocohort/reference/join_metadata.md) hand cohort metadata to a `SummarizedExperiment`, a Seurat object, or a data frame. |
| Cross-species translation | [`translate()`](https://www.samuelbharti.com/biocohort/reference/translate.md) moves a feature table across genome builds or species: liftover for coordinates, ortholog mapping for genes. |
| One file per study | [`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md) and [`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md) keep a study as a YAML file, which a JSON Schema describes, and CSV files for the manifest and the logs. |

## Documentation

The package website includes:

- **[Get
  started](https://www.samuelbharti.com/biocohort/articles/biocohort.html)**:
  a manifest, a cohort, and a sample sheet, end to end.
- **[Tumor and normal exomes with
  nf-core/sarek](https://www.samuelbharti.com/biocohort/articles/tumor-normal-sarek.html)**:
  a sample list with a mistake in it, the sarek sample sheet, and the
  contamination of each pair read back.
- **[RNA and protein from one
  study](https://www.samuelbharti.com/biocohort/articles/multi-omics-contrasts.html)**:
  two sample sheets in one cohort, typed columns, declared contrasts,
  and the `colData` of a DESeq2 run.
- **[A study folder in
  git](https://www.samuelbharti.com/biocohort/articles/study-folder.html)**:
  paths that differ per machine, QC decisions as text, and a schema
  check before each commit.
- **[Reading a study folder from
  Python](https://www.samuelbharti.com/biocohort/articles/python.html)**:
  pandas, the JSON Schema, and a Snakemake workflow.
- **[Checking a study folder from
  Node.js](https://www.samuelbharti.com/biocohort/articles/javascript.html)**:
  the schema with Ajv, completeness and pairs, and a check on every pull
  request.
- **[Glossary](https://www.samuelbharti.com/biocohort/articles/glossary.html)**:
  the terms the package uses, such as subject, sample map, and pair.
- **[Naming
  conventions](https://www.samuelbharti.com/biocohort/articles/naming-conventions.html)**:
  the column names, assay labels, sample id formats, and function names.

## Contributing

See
[CONTRIBUTING.md](https://github.com/samuelbharti/biocohort/blob/main/CONTRIBUTING.md)
for the development workflow.

## License

MIT. See
[LICENSE](https://github.com/samuelbharti/biocohort/blob/main/LICENSE).
