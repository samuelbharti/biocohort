# The biocohort manifest

A manifest lists the samples of a study, one row per sample. biocohort reads
it with `read_manifest()`, checks it with `validate_manifest()`, and splits it
into a subject table and a sample map. This page describes the file so that a
tool in another language can write or check one.

## File

- CSV (`.csv`), tab-separated text (`.tsv` or `.tab`), or Excel (`.xlsx` or
  `.xls`). For any other extension the delimiter is guessed from the first
  line.
- The first row holds the column names.
- Every value is read as text. An id such as `007` stays `007`.
- An empty cell, or the text `NA`, is a missing value.
- Several files can make one manifest. They are stacked by column name, and a
  column that one file lacks is missing in that file's rows.

## Columns

Three columns are required and can never be missing:

| Column | Meaning |
|---|---|
| `subject_id` | The person, animal, or other individual the sample came from. |
| `assay` | The assay label, such as `wes`, `bulk_rna`, or `scrna`. Free text. |
| `sample_id` | The sample. |

`role` is optional. It names the part a sample plays within its assay, such
as `tumor` or `normal`, and is missing when absent.

`species` is required by the cohort, one value per subject. It can come from
the file or from the `species` key of the study file. It is stored in lower
case, so `Rat` and `rat` are one species.

### Sample-level columns

These columns stay in the sample map, one value per sample: `subject_id`,
`assay`, `sample_id`, `role`, and the following when present:

`specimen_id`, `library_id`, `vendor_id`, `replicate`, `lane`, `run`,
`flowcell`, `strandedness`, `fastq_1`, `fastq_2`, `bam`, `cram`, `vcf`,
`matrix_dir`, `h5`, `qc_status`, `qc_reason`.

Any other column that varies per sample is named in `sample_cols`, either as
an argument or as the `sample_cols` key of the study file.

### Subject-level columns

Every other column, such as `sex`, `strain`, `genotype`, or `age`, describes
the subject. All rows of one subject hold the same value. A row where the
value is missing does not conflict with a row that gives it; the given value
is kept. Two different given values for one subject are an error.

## Rules

- `subject_id`, `sample_id`, `assay`, and `role` are kept as written. A value
  with a space at the start or the end is an error, and so are two values
  that differ only by letter case, such as `R1` and `r1`.
- `sample_id` is unique across the whole file. With `unique_by` set to
  `assay` and `sample_id`, one sample id can repeat across assays but not
  within one assay. `allow_duplicates: true` in the study file turns this
  check off.

## Example

```
subject_id,species,sex,assay,sample_id,role,fastq_1
R1,rat,F,wes,R1_T,tumor,fastq/R1_T_1.fq.gz
R1,rat,F,wes,R1_N,normal,fastq/R1_N_1.fq.gz
R2,rat,M,wes,R2_T,tumor,fastq/R2_T_1.fq.gz
R2,rat,M,bulk_rna,R2_RNA,,fastq/R2_RNA_1.fq.gz
```

Subjects `R1` and `R2` each get one row in the subject table, with `species`
and `sex`. Each of the four samples gets one row in the sample map, with its
`role` and `fastq_1`.

## Corrections file

A corrections file changes manifest values before the checks run, and records
why. It is a `.csv` or `.tsv` file with these columns, all text:

| Column | Meaning |
|---|---|
| `level` | `subject` or `sample`. |
| `id` | The subject id or sample id to change. |
| `column` | The manifest column to change. |
| `value` | The new value. An empty value or `NA` clears the cell. |
| `reason` | Why the value changed. |

## Study file

The study file that points to the manifest is described by
`study.schema.json` in the same folder.
