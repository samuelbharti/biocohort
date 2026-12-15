# Naming conventions

The column names, assay labels, and sample id formats biocohort expects,
and the names of the columns it adds.

## Column names

### Subject-level metadata (`subject_tbl`)

| Column | Type | Description |
|----|----|----|
| `subject_id` | character | A unique subject id. |
| `species` | character | The subject’s species, for example “rat” or “mouse”. Any value, stored in lower case. |
| `sex` | character | Biological sex: “M”, “F”, or `NA` if unknown. |
| `strain` | character | Strain or breed, for example “Fischer 344” or “B6”. |
| `genotype` | character | Genetic background or modification, for example “WT”, “KO”, “HET”. |
| `cohort` | character | Treatment group or cohort membership, for example “Control”, “Treatment_A”. |
| `timepoint` | character | Study visit, age, or collection date, for example “Day_0”, “Week_12”, “8wks”. |
| `notes` | character | Free-form annotations. |

### Sample mapping columns (`sample_map`)

`sample_map` is the long-format sample table: one row per sample, for
any number of assays and roles. A new assay adds rows to it.

| Column | Type | Description |
|----|----|----|
| `subject_id` | character | Reference to a subject in `subject_tbl`. |
| `assay` | character | The assay, a free-form value, for example `"wgs"`, `"wes"`, `"atac"`, `"bulk_rna"`, `"scrna"`. |
| `sample_id` | character | A unique sample id. |
| `role` | character | The sample’s role within its assay, for example `"tumor"`, `"normal"`, or `NA` when it does not apply. |

Other sample-level columns, such as `fastq_1`, `fastq_2`, `bam`, `lane`,
or `replicate`, stay in `sample_map` when
[`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
already knows the name, or when it is passed in the `sample_cols`
argument. A column that varies within a subject but is not recognized or
declared trips the subject-level conflict check instead.

### Completeness summary columns (`completeness_tbl`)

| Column       | Type      | Description                                    |
|--------------|-----------|------------------------------------------------|
| `subject_id` | character | Reference to a subject in `subject_tbl`.       |
| `assay`      | character | The assay, matching values in `sample_map`.    |
| `n_samples`  | integer   | Sample count for the subject within the assay. |

## Assay type values

`assay` takes any value. Pick one lower-case label per assay and reuse
it. Common examples:

| Assay | Code | Description |
|----|----|----|
| Whole genome sequencing | `"wgs"` | Whole genome DNA sequencing. |
| Whole exome sequencing | `"wes"` | Exome capture and sequencing. |
| ATAC-seq | `"atac"` | Chromatin accessibility. |
| Bulk RNA-seq | `"bulk_rna"` | Bulk transcriptomics. |
| Single-cell / single-nucleus RNA-seq | `"scrna"` | Single-cell or single-nucleus transcriptomics. |

## Sample id formats

biocohort does not check the format of a sample id. Pick one convention
for a project and keep it. An id that holds the assay and the role is
easier to read:

| Sample | Format | Examples |
|----|----|----|
| Tumor | `{assay}_T{subject}` | `wes_T101`, `wgs_T001` |
| Normal | `{assay}_N{subject}` | `wes_N101`, `wgs_N001` |
| Single-cell or RNA | `{assay}_{subject}_{rep}` | `scrna_101_1`, `bulk_rna_101_2` |

Pairs are not stored in `sample_map`.
[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
builds them on demand from any two roles, with a `pair_id` of
`{sample_id_a}__{sample_id_b}`, for example `"wes_T101__wes_N101"`.

## Columns the package adds

| Column | Table | Added by |
|----|----|----|
| `qc_status`, `qc_reason` | `sample_map` | `cohort_qc(scope = "sample", action = "flag")` |
| `subject_qc_status`, `subject_qc_reason` | `subject_tbl` | `cohort_qc(scope = "subject", action = "flag")` |
| `source` | `sample_map` | [`cohort_bind()`](https://www.samuelbharti.com/biocohort/reference/cohort_bind.md), the name of the cohort each sample came from |
| `sample_id_a`, `sample_id_b`, `pair_id` | the result of [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md) | [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md) |
| `file_<key>`, such as `file_sample_id` | a loaded analysis table | [`load_analysis()`](https://www.samuelbharti.com/biocohort/reference/load_analysis.md), when a file’s own key differs from the unit key |

## Function names

- Constructors end in `_new()`:
  [`study_new()`](https://www.samuelbharti.com/biocohort/reference/study_new.md),
  [`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md),
  [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md),
  [`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md).
- The two validators start with `validate_`:
  [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
  and
  [`validate_cohort()`](https://www.samuelbharti.com/biocohort/reference/validate_cohort.md).
- Accessors are plain nouns:
  [`subjects()`](https://www.samuelbharti.com/biocohort/reference/subjects.md),
  [`samples()`](https://www.samuelbharti.com/biocohort/reference/samples.md),
  [`completeness()`](https://www.samuelbharti.com/biocohort/reference/completeness.md).
- Most readers and writers start with `read_` and `write_`, such as
  [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md)
  and
  [`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md).
  [`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md)
  and
  [`cohort_read()`](https://www.samuelbharti.com/biocohort/reference/cohort_read.md)
  start with `cohort_`.
- S7 classes use PascalCase: `Study`, `Subject`, `Cohort`,
  `AnalysisSpec`, `Contrast`.

## Further reading

The
[Glossary](https://www.samuelbharti.com/biocohort/articles/glossary.md)
defines the terms used here.
