# biocohort: Cohort Objects for Subjects and Samples in Omics Studies

biocohort keeps the subjects, samples, and analysis outputs of a study
in one validated object, called a `Cohort`. Species and assays are
values in the `species` and `assay` columns, so the same functions work
for a rat exome study, a mouse single-cell study, a proteomics study, or
any other organism and assay.

## From a manifest to a cohort

- [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md)
  reads a manifest from CSV, TSV, or Excel and returns `subject_tbl` and
  `sample_map`.
  [`manifest_from_wide()`](https://www.samuelbharti.com/biocohort/reference/manifest_from_wide.md)
  reshapes a wide, one-row-per-subject table into the long form first.

- [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
  does the actual checking: it coerces every column to character, fills
  in `role` and `species` where they are missing, and splits
  subject-level columns from sample-level ones.

- [`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md)
  builds a `Cohort` from validated tables.
  [`study_new()`](https://www.samuelbharti.com/biocohort/reference/study_new.md)
  attaches optional project metadata (title, aims, genome builds).

## Reading a cohort

- [`subjects()`](https://www.samuelbharti.com/biocohort/reference/subjects.md),
  [`samples()`](https://www.samuelbharti.com/biocohort/reference/samples.md),
  and
  [`completeness()`](https://www.samuelbharti.com/biocohort/reference/completeness.md)
  return plain tibbles.

- [`subject()`](https://www.samuelbharti.com/biocohort/reference/cohort-subject.md)
  reads one subject as a `Subject` object.

- [`cohort_filter()`](https://www.samuelbharti.com/biocohort/reference/cohort_filter.md)
  keeps a subset of subjects or assays and returns a cohort that is
  still valid.

- [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
  pairs the samples of any two roles, `role_a` and `role_b`, within each
  subject and assay of `sample_map`.

## Quality control, groups, and derived columns

- [`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
  flags or drops subjects or samples, with a required reason. Every call
  adds to the QC log, which survives later
  [`cohort_filter()`](https://www.samuelbharti.com/biocohort/reference/cohort_filter.md)
  calls.
  [`qc_log()`](https://www.samuelbharti.com/biocohort/reference/qc_log.md)
  reads it.

- [`cohort_groups()`](https://www.samuelbharti.com/biocohort/reference/cohort_groups.md)
  groups a cohort's subjects by one or more columns.
  [`cohort_contrasts()`](https://www.samuelbharti.com/biocohort/reference/cohort_contrasts.md)
  enumerates every pairwise contrast between those groups, ready to
  filter one side against the other.

- [`cohort_derive()`](https://www.samuelbharti.com/biocohort/reference/cohort_derive.md)
  bins an existing numeric column at named cutoffs and writes the result
  as a new column. The cutoffs are an argument, and the derive log
  records them for every call.
  [`derive_log()`](https://www.samuelbharti.com/biocohort/reference/derive_log.md)
  reads it.

## Writing files for other tools

- [`sample_sheet()`](https://www.samuelbharti.com/biocohort/reference/sample_sheet.md)
  writes the sample list a pipeline expects, with built-in templates for
  a few common nf-core pipelines.

- [`check_paths()`](https://www.samuelbharti.com/biocohort/reference/check_paths.md)
  tests that the file paths named in a cohort exist.

- [`as_coldata()`](https://www.samuelbharti.com/biocohort/reference/as_coldata.md)
  and
  [`join_metadata()`](https://www.samuelbharti.com/biocohort/reference/join_metadata.md)
  carry cohort metadata into a `SummarizedExperiment`, a Seurat object,
  or a plain data frame.

- [`write_manifest()`](https://www.samuelbharti.com/biocohort/reference/write_manifest.md),
  [`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md),
  and
  [`cohort_read()`](https://www.samuelbharti.com/biocohort/reference/cohort_read.md)
  keep a cohort as a file in a project instead of a script that rebuilds
  it each time.

## Analysis outputs

- [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
  and
  [`analysis_register()`](https://www.samuelbharti.com/biocohort/reference/analysis_register.md)
  describe where an analysis writes its output and how to read it back.

- [`load_analysis()`](https://www.samuelbharti.com/biocohort/reference/load_analysis.md)
  and
  [`load_analyses()`](https://www.samuelbharti.com/biocohort/reference/load_analyses.md)
  resolve the path for every subject, sample, pair, or contrast, or the
  one cohort-level path, read the files, and record which ones were
  found.

## Cross-species translation

- [`translate()`](https://www.samuelbharti.com/biocohort/reference/translate.md)
  moves a feature table across genome builds or species. Coordinate
  features go through a liftover backend
  ([`liftover_intervals()`](https://www.samuelbharti.com/biocohort/reference/liftover_intervals.md)).
  Gene features go through an ortholog backend
  ([`ortholog_genes()`](https://www.samuelbharti.com/biocohort/reference/ortholog_genes.md)).
  [`register_liftover_backend()`](https://www.samuelbharti.com/biocohort/reference/register_liftover_backend.md)
  and
  [`register_ortholog_backend()`](https://www.samuelbharti.com/biocohort/reference/register_ortholog_backend.md)
  add other backends.

## Configuration

- [`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
  builds a cohort from one YAML file that names the study, the manifest,
  the file paths, and the registered analyses.
  [`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
  writes one back.

- [`apply_corrections()`](https://www.samuelbharti.com/biocohort/reference/apply_corrections.md)
  and
  [`read_corrections()`](https://www.samuelbharti.com/biocohort/reference/read_corrections.md)
  apply documented overrides to a manifest and record each one in the
  corrections log, an audit trail that
  [`corrections_log()`](https://www.samuelbharti.com/biocohort/reference/corrections_log.md)
  returns.

## Data tables

- `subject_tbl`: one row per subject. Always has `subject_id` and
  `species`, plus any other subject-level metadata (`sex`, `genotype`,
  `strain`, ...).

- `sample_map`: one row per sample, in long format. Always has
  `subject_id`, `assay`, `sample_id`, and `role`. A new assay is a new
  row, never a new column.

- `completeness_tbl`: one row per `subject_id` and `assay` pair, with
  the sample count.

## Further reading

Three articles ship with the package.
[`vignette("biocohort", package = "biocohort")`](https://www.samuelbharti.com/biocohort/articles/biocohort.md)
walks through a manifest, a cohort, and a sample sheet end to end.
[`vignette("glossary", package = "biocohort")`](https://www.samuelbharti.com/biocohort/articles/glossary.md)
defines the terms used across the package.
[`vignette("naming-conventions", package = "biocohort")`](https://www.samuelbharti.com/biocohort/articles/naming-conventions.md)
lists the column names, assay labels, sample id formats, and function
names.

## See also

Useful links:

- <https://www.samuelbharti.com/biocohort/>

- <https://github.com/samuelbharti/biocohort>

- Report bugs at <https://github.com/samuelbharti/biocohort/issues>

## Author

**Maintainer**: Samuel Bharti <samuelbharti.io@gmail.com>
([ORCID](https://orcid.org/0000-0003-4190-7058)) \[copyright holder\]

Authors:

- Samuel Bharti <samuelbharti.io@gmail.com>
  ([ORCID](https://orcid.org/0000-0003-4190-7058)) \[copyright holder\]

Other contributors:

- Barret Schloerke <barret@posit.co>
  ([ORCID](https://orcid.org/0000-0001-9986-114X)) \[thesis advisor\]

- Carson Sievert <carson@posit.co>
  ([ORCID](https://orcid.org/0000-0002-4958-2844)) \[thesis advisor\]

- Posit Software, PBC ([ROR](https://ror.org/03wc8by49)) \[copyright
  holder, funder\]
