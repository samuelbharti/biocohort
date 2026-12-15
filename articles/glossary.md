# Glossary

The terms biocohort uses in its documentation and code.

## Study, subject, and sample

| Term | Definition |
|----|----|
| **Study** | Project metadata: an id, a title, and an optional description, hypotheses, aims, assays, genome builds, tags, and free-form `extra` fields. A cohort can hold one in `cohort@study`. |
| **Subject** | One organism in a study, with a unique `subject_id` and a `species`. A row of `subject_tbl`. `subject(cohort, id)` reads one row as a `Subject` object. |
| **Species** | A free-form value such as `rat`, `mouse`, or `human`, stored in lower case. Every subject has one. |
| **Sample** | One specimen taken from a subject for one assay, with its own `sample_id`. A row of `sample_map`. |
| **Assay** | The measurement made on a sample, such as `wgs`, `wes`, `atac`, `bulk_rna`, or `scrna`. A free-form value in the `assay` column, so a new assay is a new value in that column. |
| **Role** | The part a sample plays within its assay, such as `tumor` and `normal`, or `case` and `control`. Missing when the design has no roles. |
| **Pair** | Two samples of one subject and one assay with different roles, such as a tumor and its normal. [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md) builds the pairs from `sample_map` when asked, with `role_a` and `role_b` naming the two roles. The `pair_id` is the two sample ids joined by `sep` (`pair_sep` in an analysis spec), `__` by default. Pairs are not stored. |
| **Cohort** | The object that holds a study’s subjects and samples: `subject_tbl`, `sample_map`, an optional `Study`, file paths, analysis specs, loaded analysis tables, logs, a column dictionary, and declared contrasts. |

## Tables

| Table | Rows | Columns |
|----|----|----|
| `subject_tbl` | One per subject. | `subject_id`, `species`, and subject-level columns such as `sex`, `strain`, `genotype`, `cohort`, `timepoint`. |
| `sample_map` | One per sample. | `subject_id`, `assay`, `sample_id`, `role`, and sample-level columns such as `fastq_1` or `replicate`. |
| `completeness_tbl` | One per subject and assay. | `subject_id`, `assay`, `n_samples`. |

## Input files

| Term | Definition |
|----|----|
| **Manifest** | A CSV, TSV, or Excel file with one row per sample. [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md) reads it and [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md) splits it into `subject_tbl` and `sample_map`. The required columns are `subject_id`, `assay`, and `sample_id`. A subject-level column holds one value per subject, and a row where the value is missing takes it from the subject’s other rows. |
| **Corrections file** | A table of manual fixes to a manifest, one fix and its reason per row. [`apply_corrections()`](https://www.samuelbharti.com/biocohort/reference/apply_corrections.md) applies it. |
| **Study file** | A YAML file that names the study, the manifest, the paths, the analyses, the contrasts, and the logs. [`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md) builds a cohort from it. A JSON Schema in the package describes it. |
| **Sample sheet** | The input table a pipeline reads, such as the samplesheet of nf-core/rnaseq or nf-core/sarek. [`sample_sheet()`](https://www.samuelbharti.com/biocohort/reference/sample_sheet.md) writes one from a cohort. |

## Analyses

| Term | Definition |
|----|----|
| **AnalysisSpec** | Where one analysis writes its files and how to read them back: `assay`, `level`, `path_template`, `reader`, and `key_cols`. |
| **Level** | How many files an analysis writes: one per subject, sample, pair, or contrast, or one for the whole cohort. |
| **Path template** | A file path with tokens such as `{root}`, `{subject_id}`, `{sample_id}`, `{pair_id}`, and `{contrast_id}`, filled in once for each unit of the level. |
| **Registry** | The analysis specs of a cohort, in `cohort@registry`, named by `spec@name`. |
| **Loaded analysis** | A table read by [`load_analyses()`](https://www.samuelbharti.com/biocohort/reference/load_analyses.md) and stored in `cohort@analyses` under the spec name. [`load_analysis()`](https://www.samuelbharti.com/biocohort/reference/load_analysis.md) returns the table without storing it. |
| **Paths** | A named list in `cohort@paths`. A spec’s `root_key` names the entry used as `{root}`. |

## Groups and contrasts

| Term | Definition |
|----|----|
| **Group** | The subjects that share the values of one or more columns, as [`cohort_groups()`](https://www.samuelbharti.com/biocohort/reference/cohort_groups.md) lists them. |
| **Contrast** | A comparison between two groups of one column, such as `KO` against `WT` in `genotype`. [`cohort_contrasts()`](https://www.samuelbharti.com/biocohort/reference/cohort_contrasts.md) lists every pairwise comparison of a grouping. The comparisons a study chose are built with [`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md) and kept in the cohort with [`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md). |

## Records

| Term | Definition |
|----|----|
| **QC log** | One row per subject or sample that [`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md) flagged or dropped, with the reason. Read with [`qc_log()`](https://www.samuelbharti.com/biocohort/reference/qc_log.md). |
| **Derive log** | One row per [`cohort_derive()`](https://www.samuelbharti.com/biocohort/reference/cohort_derive.md) call, with the source column and the cutoffs. Read with [`derive_log()`](https://www.samuelbharti.com/biocohort/reference/derive_log.md). |
| **Corrections log** | One row per applied correction, with the old value, the new value, and the reason. Read with [`corrections_log()`](https://www.samuelbharti.com/biocohort/reference/corrections_log.md). |
| **Column dictionary** | A type, a label, a unit, and the allowed values of a column. Read with [`cohort_dictionary()`](https://www.samuelbharti.com/biocohort/reference/cohort_dictionary.md). |

## Subject-level columns

| Term | Definition |
|----|----|
| **Genotype** | The genetic background of a subject, such as `WT` (wild type), `KO` (knockout), or `HET` (heterozygous). |
| **Sex** | The biological sex of a subject, such as `M` or `F`. |
| **Strain** | The inbred strain or breed of a subject, such as `Fischer 344` or `B6`. |
| **cohort** (column) | A treatment group or condition, such as `Control` or `Treatment_A`. This column is a subject-level value; a `Cohort` object is the whole study. |
| **Timepoint** | A study visit, age, or collection date, such as `Day 0` or `Week 12`. |

## Objects

| Term | Definition |
|----|----|
| **S7 class** | The class system of the S7 package. `Study`, `Subject`, `Cohort`, `AnalysisSpec`, and `Contrast` are S7 classes. |
| **Property** | A named field of an S7 object, read with `@`, such as `cohort@subject_tbl` or `study@title`. A function that changes a cohort returns a new cohort and leaves its input as it was. |

## Further reading

[Naming
conventions](https://www.samuelbharti.com/biocohort/articles/naming-conventions.md)
lists the column names, assay labels, and sample id formats the examples
use.
