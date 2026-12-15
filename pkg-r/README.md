# biocohort <img src="man/figures/logo.png" align="right" height="139" alt="biocohort hex logo" />

<!-- badges: start -->
[![CRAN status](https://www.r-pkg.org/badges/version/biocohort)](https://CRAN.R-project.org/package=biocohort)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![R-CMD-check](https://github.com/samuelbharti/biocohort/actions/workflows/r.yml/badge.svg)](https://github.com/samuelbharti/biocohort/actions/workflows/r.yml)
[![r-universe](https://samuelbharti.r-universe.dev/badges/biocohort)](https://samuelbharti.r-universe.dev/biocohort)
[![DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.22685057-1682D4)](https://doi.org/10.5281/zenodo.22685057)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://github.com/samuelbharti/biocohort/blob/main/LICENSE)
<!-- badges: end -->

biocohort keeps the subjects, samples, and analysis outputs of a study in
one validated object. Species and assay are ordinary values in the data, so
the same functions work for any organism and any omics assay.

Bioconductor's `MultiAssayExperiment` lines up data that is already loaded.
biocohort works one step earlier, before anything is loaded: the manifest, the
file paths, the sample sheet, and the record of each manual fix.

## Installation

From CRAN:

```r
install.packages("biocohort")
```

The development version, from GitHub:

```r
pak::pak("samuelbharti/biocohort/pkg-r")
```

or from r-universe:

```r
install.packages("biocohort", repos = "https://samuelbharti.r-universe.dev")
```

## Quick start

A manifest is one long-format table, one row per sample. Four columns give
the study its structure: `subject_id`, `assay`, `sample_id`, and `role`. Every
other column is metadata.

```csv
subject_id,species,genotype,assay,sample_id,role
R1,rat,WT,wes,T1,tumor
R1,rat,WT,wes,N1,normal
R2,rat,KO,wes,T2,tumor
R2,rat,KO,wes,N2,normal
```

```r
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
`manifest_from_wide()` turns that into the long form first:

```r
id_cols <- data.frame(
  column = c("wes_tumor_id", "wes_normal_id"),
  assay = c("wes", "wes"),
  role = c("tumor", "normal")
)
long <- manifest_from_wide(wide_table, id_cols)
```

## Functions

| Task | Functions |
|---|---|
| Read and check a manifest | `read_manifest()` reads CSV, TSV, or Excel as text, so `007` keeps its leading zero, and stacks several files into one. `validate_manifest()` splits subject columns from sample columns. `manifest_problems()` lists every problem as a table. |
| Build and read a cohort | `cohort_new()`, `subjects()`, `samples()`, `completeness()`, `sample_pairs()`. Each accessor returns a tibble. |
| Subset and combine | `cohort_filter()` keeps a subset and every table in step. `cohort_bind()` combines two or more cohorts. |
| Quality control | `cohort_qc()` flags or drops subjects or samples with a reason, and `qc_log()` lists each call. |
| Groups and contrasts | `cohort_groups()` and `cohort_contrasts()` list groups and every pairwise comparison. `contrast_new()` and `contrast_register()` keep the comparisons a study declared. |
| Derived columns | `cohort_derive()` bins a numeric column at named cutoffs and records the cutoffs in the derive log, which `derive_log()` returns. |
| Column types | A column dictionary, set in `cohort_new()` and read with `cohort_dictionary()`, gives a column a type, label, unit, and allowed values. |
| Manual fixes | `apply_corrections()` applies a table of overrides, each with a reason, and `corrections_log()` lists what changed. |
| Pipeline input | `sample_sheet()` writes the sample sheet a pipeline reads, and `check_paths()` checks that its files exist. |
| Analysis outputs | `analysis_spec_new()` describes where an analysis writes one file per subject, sample, pair, contrast, or the whole cohort. `load_analyses()` reads them back, and `analysis_files()` lists each file with its size and modified time. |
| Other analysis objects | `as_coldata()` and `join_metadata()` hand cohort metadata to a `SummarizedExperiment`, a Seurat object, or a data frame. |
| Cross-species translation | `translate()` moves a feature table across genome builds or species: liftover for coordinates, ortholog mapping for genes. |
| One file per study | `read_study_yaml()` and `write_study_yaml()` keep a study as a YAML file, which a JSON Schema describes, and CSV files for the manifest and the logs. |

## Documentation

The package website includes:

- **[Get started](https://www.samuelbharti.com/biocohort/articles/biocohort.html)**: a manifest, a cohort, and a sample sheet, end to end.
- **[Tumor and normal exomes with nf-core/sarek](https://www.samuelbharti.com/biocohort/articles/tumor-normal-sarek.html)**: a sample list with a mistake in it, the sarek sample sheet, and the contamination of each pair read back.
- **[RNA and protein from one study](https://www.samuelbharti.com/biocohort/articles/multi-omics-contrasts.html)**: two sample sheets in one cohort, typed columns, declared contrasts, and the `colData` of a DESeq2 run.
- **[A study folder in git](https://www.samuelbharti.com/biocohort/articles/study-folder.html)**: paths that differ per machine, QC decisions as text, and a schema check before each commit.
- **[Reading a study folder from Python](https://www.samuelbharti.com/biocohort/articles/python.html)**: pandas, the JSON Schema, and a Snakemake workflow.
- **[Checking a study folder from Node.js](https://www.samuelbharti.com/biocohort/articles/javascript.html)**: the schema with Ajv, completeness and pairs, and a check on every pull request.
- **[Glossary](https://www.samuelbharti.com/biocohort/articles/glossary.html)**: the terms the package uses, such as subject, sample map, and pair.
- **[Naming conventions](https://www.samuelbharti.com/biocohort/articles/naming-conventions.html)**: the column names, assay labels, sample id formats, and function names.

## Contributing

See [CONTRIBUTING.md](https://github.com/samuelbharti/biocohort/blob/main/CONTRIBUTING.md)
for the development workflow.

## License

MIT. See [LICENSE](https://github.com/samuelbharti/biocohort/blob/main/LICENSE).
