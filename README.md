# biocohort <img src="pkg-r/man/figures/logo.png" align="right" height="139" alt="biocohort hex logo" />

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

**Documentation**: <https://www.samuelbharti.com/biocohort/>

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

## Usage

A manifest is one long-format table, one row per sample. Four columns give the
study its structure: `subject_id`, `assay`, `sample_id`, and `role`. Every other
column is metadata.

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
```

[pkg-r/README.md](pkg-r/README.md) covers the rest, including the sample sheet
a pipeline reads and the record of every manual fix.

## Motivation

Most studies start with a spreadsheet of subjects, a folder of sample ids that
do not quite match it, and a script that fixes the mismatch by hand. The script
is then rewritten for the next study. biocohort reads the manifest once into a
checked object, writes the sample sheet the pipeline reads, and records each
manual fix with its reason, so six months later the reason is still there.

No list of species or assays is built in. Rat, mouse, and human all work, and so
does the assay the lab adds next month.

Bioconductor's `MultiAssayExperiment` lines up data that is already loaded.
biocohort works one step earlier, before anything is loaded: the manifest, the
file paths, the sample sheet, and the record of each fix. When the data is
loaded, `as_coldata()` hands the sample table to `SummarizedExperiment` or
DESeq2 as `colData`.

## Repository layout

The R package lives in `pkg-r/`, not at the repository root, so package commands
run against that path. See [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow.

## Documentation

[pkg-r/README.md](pkg-r/README.md) has a runnable quick start and the full
list of what the package does. The docs site has these articles:

- **[Get started](https://www.samuelbharti.com/biocohort/articles/biocohort.html)**: a manifest, a cohort, and a sample sheet, end to end.
- **[Tumor and normal exomes with nf-core/sarek](https://www.samuelbharti.com/biocohort/articles/tumor-normal-sarek.html)**: a sample list with a mistake in it, the sarek sample sheet, and the contamination of each pair read back.
- **[RNA and protein from one study](https://www.samuelbharti.com/biocohort/articles/multi-omics-contrasts.html)**: two sample sheets in one cohort, typed columns, declared contrasts, and the `colData` of a DESeq2 run.
- **[A study folder in git](https://www.samuelbharti.com/biocohort/articles/study-folder.html)**: paths that differ per machine, QC decisions as text, and a schema check before each commit.
- **[Reading a study folder from Python](https://www.samuelbharti.com/biocohort/articles/python.html)**: pandas, the JSON Schema, and a Snakemake workflow.
- **[Checking a study folder from Node.js](https://www.samuelbharti.com/biocohort/articles/javascript.html)**: the schema with Ajv, completeness and pairs, and a check on every pull request.
- **[Glossary](https://www.samuelbharti.com/biocohort/articles/glossary.html)**: the terms the package uses, such as subject, sample map, and pair.
- **[Naming conventions](https://www.samuelbharti.com/biocohort/articles/naming-conventions.html)**: the column names, assay labels, sample id formats, and function names.

## Citation

The package is archived on Zenodo. Use the concept DOI, which always resolves to
the newest archived release:

> Bharti, S. (2026). *biocohort: Cohort Objects for Subjects and Samples in
> Omics Studies*. Zenodo. <https://doi.org/10.5281/zenodo.22685057>

To pin the exact version you used, take its DOI from `CITATION.cff`, which
lists one DOI per archived release. GitHub's "Cite this repository" button reads
the same file, and in R, `citation("biocohort")` prints the same reference.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for the development workflow.

## License

MIT. See [LICENSE](https://github.com/samuelbharti/biocohort/blob/main/LICENSE).
