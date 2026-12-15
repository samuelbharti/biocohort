# biocohort (development version)

- README: a CRAN badge, and installation from CRAN first.
- Breaking change: `cohort_qc(scope = "subject", action = "flag")` now
  writes `subject_qc_status` and `subject_qc_reason` to `subject_tbl`. It
  used the same names as the sample scope, `qc_status` and `qc_reason`.
  With both scopes flagged, `write_manifest()` and `write_study_yaml()`
  failed, and a subject flag alone moved to the samples after a write and a
  read. Code that reads the subject flag by its old name needs the new one.
  `cohort_read()` renames the old columns in a cohort saved by 0.1.x.
- `write_manifest()` and `samples(with_subjects = TRUE)` (and so
  `as_coldata()`, `join_metadata()` and `sample_sheet()`) now stop with a
  clear error when a column other than `subject_id` is in both tables. Before,
  the join renamed the pair to `.x` and `.y`, and `write_manifest()` failed
  with an internal error. `cohort_derive()` no longer creates a column whose
  name is used at the other level.
- `validate_manifest()` and `read_manifest()` no longer treat a missing
  subject value as a conflict when another row of the same subject gives
  the value. The given value fills the subject row. Two different given
  values are still a conflict. `missing_is_conflict = TRUE` keeps the old
  check (#75).
- `AnalysisSpec` has a fourth level, `"sample"`, for pipelines that write one
  file per sample. Its path template takes `{sample_id}` and `{role}`, its
  default `key_cols` are `subject_id` and `sample_id`, and
  `cohort_filter()` trims a loaded sample-level table to the kept samples
  (#73).
- `analysis_files()` now records the `size`, `modified` time and `sha256`
  checksum of each file, so a report can show which inputs changed since
  the last run. The checksum is filled with `checksum = TRUE` in
  `load_analysis()` and `load_analyses()` (#79). `load_analyses()` now keeps
  the file tables of earlier loads when it loads one analysis at a time.
  `load_analysis()` and `load_analyses()` (#79).
- `write_study_yaml()` writes the QC, derive and corrections logs as CSV
  files next to the manifest and lists them under a new `logs:` key.
  `read_study_yaml()` reads them back, so a study folder in git keeps the
  reason for each QC flag (#78).
- `Cohort` has a `corrections` property, set with the new `corrections`
  argument of `cohort_new()`. `corrections_log()` accepts a cohort, and
  `read_study_yaml()` keeps the audit of the corrections it applies.
  `cohort_read()` gives a cohort saved by 0.1.x the new property.
- `read_manifest()` takes several files and stacks them into one manifest,
  for example one sample sheet per assay. A name on a path fills the
  `assay` column of a file that has none, and a conflict across files names
  the files. The study YAML `manifest:` key accepts a list of `path` and
  `assay` entries (#75).
- A cohort can hold a column dictionary with a type, a label, a unit, and
  the allowed values of each column. Set it with the new `dictionary`
  argument of `cohort_new()` or a `dictionary:` file in the study YAML, and
  read it with `cohort_dictionary()`. The tables stay text; `subjects()`,
  `samples()` and `as_coldata()` apply the types with `typed = TRUE` (#77).
- `load_analysis()` and `load_analyses()` take `lazy = TRUE` for a
  cohort-level table larger than memory. With the new format
  `parquet_dataset`, whose default reader is `arrow::open_dataset`, the
  cohort holds an arrow Dataset and no row is read. `cohort_filter()`
  filters it by `subject_id` and it stays lazy. `translate()` skips a table
  that is not a data frame, with a warning (#74).
- `cohort_bind()` combines two or more cohorts. A `links` table maps the
  subject ids of each cohort to one id per person, and `separate = TRUE`
  marks cohorts of different people by putting the cohort name in front
  of each id.
  The sample map and the logs get a `source` column (#76).
- `load_analysis()` no longer prints a column summary for every file read
  with the default csv or tsv reader (#88).
- `load_analysis()` warns when a file's own key column, such as its
  `sample_id`, differs from the unit key, and keeps the file's values in
  `file_sample_id` (#101).
- `cohort_filter()`, and so `cohort_qc(action = "drop")`, now filters a
  loaded table keyed by `sample_id` even when it has no `subject_id`
  column. A table counts as keyed by sample when every `sample_id` value is
  a sample of the cohort (#81).
- `validate_manifest()` now stops when a `subject_id`, `sample_id`,
  `assay`, or `role` has a space at the start or the end, or when two of
  them differ only by letter case, such as `R1` and `r1` or `WES` and
  `wes`. Each spelling used to become a separate subject, sample, assay, or
  role. Values are not rewritten (#82).
- `validate_manifest()` and `read_manifest()` take
  `unique_by = c("assay", "sample_id")`, which lets one sample id repeat
  across assays and still rejects a repeat inside one assay. The study YAML
  keeps it as a `unique_by` key, `join_metadata()` asks for `assay` when a
  sample id repeats, and `cohort_bind()` checks sample ids within each
  assay (#85).
- `manifest_problems()` runs the checks of `validate_manifest()` and returns
  every problem as one row, with the subject, the sample, and the column
  involved (#87).
- `sample_pairs()` and `analysis_spec_new()` name the two sides of a pair
  `role_a` and `role_b`, and pairs have the columns and path tokens
  `sample_id_a` and `sample_id_b`, so any two roles read naturally. The old
  names `tumor_role`, `normal_role`, `tumor_sample_id`, and
  `normal_sample_id` still work in this release, with a warning for the
  arguments. `AnalysisSpec` stores `role_a` and `role_b`, and
  `cohort_read()` moves the roles of a spec saved by 0.1.x (#89).
- `Study` and `AnalysisSpec` have an `extra` field, a named list of
  free-form metadata such as a license or a citation, which the package
  stores and does not read. The study YAML keeps it in the round trip, and
  an unknown key in a `study` or `analyses` block now names the key and
  points to `extra` (#84).
- A cohort keeps the contrasts a study declared: `contrast_new()`,
  `contrast_register()`, and `contrast_list()`, on a subject or a sample
  column. An `AnalysisSpec` with `level = "contrast"` loads one result file
  per contrast through the `{contrast_id}` token, and the study YAML keeps
  the contrasts under a `contrasts:` key (#86).
- `write_study_yaml(relative = TRUE)` writes each entry of `paths`
  relative to the study file, so a study folder can move to another
  machine. `read_study_yaml()` fills `${NAME}` in a path from the
  environment, and stops when the variable is not set. It also reads a
  `description_file` relative to the study file, as it does every other
  path (#83).
- The package ships a JSON Schema for the study YAML,
  `system.file("schema", "study.schema.json", package = "biocohort")`, and
  a description of the manifest format, `manifest.md`, in the same folder.
  A tool in another language, or a commit hook, can now check a study file
  without R. A test compares the schema with the code. `read_study_yaml()`
  now names `created_at` as an unknown key of the `study` block; it failed
  with a type error before (#90).

# biocohort 0.1.1

Resubmission to CRAN. The package code is unchanged from 0.1.0; every change
is in the documentation and the repository.

- `?biocohort` names the three articles as `vignette()` calls instead of
  linking to them by a relative path that only exists on the website, and the
  package README links to the contributing guide by its full URL. CRAN's
  pretest rejected 0.1.0 for both links.
- The `liftover_rtracklayer()` example is wrapped in `\donttest{}`. Loading
  `rtracklayer` alone takes longer than the five seconds CRAN allows an
  example.
- The `Description` field is rewritten in plainer sentences.
- New examples for `translate()` on a cohort, `translation_report()`,
  `load_analyses()`, `cohort_read()`, `register_liftover_backend()`,
  `register_ortholog_backend()`, `liftover_vcf()`, and the `Study`,
  `Subject`, `Cohort`, `AnalysisSpec`, and `TranslationResult` constructors.
  The `translation_report()` example was a comment before, not code.
- Help pages that still pointed to `orthologize()` now point to
  `translate()`.
- `citation("biocohort")` includes the Zenodo DOI.
- README: install from r-universe as well as GitHub.
- CI: a `cran` workflow runs the check the way CRAN's pretest does.

# biocohort 0.1.0

First release. Earlier drafts carried the numbers 0.1.0 to 0.3.0 and were
never tagged.

## Data model

- S7 classes `Study`, `Subject`, `Cohort`, and `AnalysisSpec`, built with
  `study_new()`, `subject_new()`, `cohort_new()`, and `analysis_spec_new()`.
  Each class validates on construction, including the raw `Study()`,
  `Subject()`, and `Cohort()` constructors.
- `validate_manifest()` takes one long-format manifest (one row per sample,
  required columns `subject_id`, `assay`, `sample_id`, optional `role` plus
  subject-level columns) and returns `subject_tbl`, `sample_map`, and
  `completeness_tbl`. Species and assays are free-form values, never a
  fixed list and never columns. Every column is coerced to character, so a
  factor or a numeric column never breaks a downstream join.
- `validate_manifest(sample_cols = )` keeps named extra columns
  (`fastq_1`, `fastq_2`, `lane`, `qc_status`, and more) at the sample level
  instead of raising a false conflict.
- `read_manifest_csv()` reads a manifest from CSV and delegates to
  `validate_manifest()`.
- `validate_cohort()` checks a `Cohort` for the four required `sample_map`
  columns, non-missing species, unique subject ids, and referential
  integrity.
- `sample_pairs()` derives tumor and normal pairs from a `sample_map` on
  demand, with configurable role labels and a `sep` argument for the pair
  id.
- `example_cohort` ships as a small demonstration dataset.

## Accessors and cohort tools

- `subjects()`, `samples()`, and `completeness()` return plain tibbles read
  from a cohort. `completeness(wide = TRUE)` gives one row per subject and
  one column per assay.
- `subject()` reads one subject from `subject_tbl` as a `Subject` object.
- `cohort_filter()` keeps a subset of subjects or assays and returns a
  cohort that is still valid. `drop_sample_ids` removes specific sample
  ids instead of naming every sample to keep.
- `print()` for `Cohort`, `Subject`, and `AnalysisSpec` shows subject and
  sample counts, extra sample columns, a QC summary, and registered
  analyses.

## Quality control

- `cohort_qc()` flags or drops subjects or samples, recording the reason in
  `qc_status`/`qc_reason` columns (flag) or by removing the matching rows
  (drop). `qc_log()` reads the audit trail every call appends to `cohort@qc`,
  which is not cleared by `cohort_filter()`, so the record survives later
  structural changes to the cohort.

## Groups and contrasts

- `cohort_groups()` groups a cohort's subjects by one or more `subject_tbl`
  columns and returns one row per combination that actually occurs, with
  the matching subject ids. `cohort_contrasts()` enumerates every pairwise
  contrast between those groups, ready to pipe into `cohort_filter()` for
  each side.

## Derived columns

- `cohort_derive()` bins an existing numeric column at one or more named
  cutoffs and writes the result as a new column on `subject_tbl` or
  `sample_map`, so a cutoff like "early onset is 120 days or under" is a
  value passed in, not code. `derive_log()` reads the provenance every call
  appends to `cohort@derived`, which, like `cohort@qc`, is not cleared by
  `cohort_filter()`.

## Reading and writing files

- `read_manifest()` reads a manifest from CSV, TSV, or Excel, always as
  text, and validates it in one call.
- `manifest_from_wide()` reshapes a wide, one-row-per-subject table with one
  id column per assay into the long form `validate_manifest()` expects.
- `write_manifest()` writes a cohort's tables back out as one manifest.
  `cohort_save()` and `cohort_read()` keep a whole cohort as an RDS file.
- `read_study_yaml()` builds a cohort from one YAML file that names the
  study, the manifest, the file paths, and the registered analyses.
  `write_study_yaml()` writes one back. Every path is resolved relative to
  the YAML file's own directory.
- `apply_corrections()` applies a table of documented overrides
  (`level`, `id`, `column`, `value`, `reason`) to a manifest before it is
  validated, and keeps an audit trail. `read_corrections()` reads that
  table from a file.

## Pipeline integration

- `sample_sheet()` writes the sample list a pipeline expects, with
  built-in templates for `nf-core/rnaseq`, `nf-core/rnavar`,
  `nf-core/atacseq`, and `nf-core/sarek`. `sample_sheet_templates()` lists
  the built-in names.
- `check_paths()` tests that the file paths named in `cohort@paths` and in
  known sample-level path columns exist, without ever raising an error.
- `as_coldata()` returns a `Cohort`'s per-sample metadata as row-named
  data, ready for a `SummarizedExperiment`'s `colData`. `join_metadata()`
  carries that metadata into a `SummarizedExperiment`, a Seurat object, or
  a plain data frame.
- `project_root()`, `project_path()`, `ensure_dir()`, and `read_dotenv()`
  find a project's root folder, build paths under it, and read a `.env`
  file.

## Analysis registry and loading

- `analysis_register()`, `analysis_list()`, and `analysis_spec()` manage
  `AnalysisSpec` entries in a cohort. `format`, `reader`, and `key_cols`
  default from the spec's `path_template` and `level` when not given.
- `load_analysis()` and `load_analyses()` resolve a spec's `path_template`
  per subject, per pair, or per cohort, read the files with the spec's
  reader, and record which files were found. Subject and pair units are
  enumerated only for the spec's own assay. `analysis_files()` returns that
  record.
- A `path_template` ending in `.parquet` now gets `arrow::read_parquet` as
  its default reader, the same way `.csv`, `.tsv`, `.txt`, and `.rds`
  already do.

## Cross-species translation (experimental)

- `translate()` moves a feature table across genome builds or species.
  Coordinate features go through a liftover backend; gene features go
  through an ortholog backend. `orthologize()` still works as an alias and
  warns once per session. `translation_report()` returns the per-analysis
  results.
- For a whole cohort, the source species is inferred from `subject_tbl`
  when every subject shares one species. A cohort with more than one
  species is split by species, translated, and recombined, as long as the
  analysis table carries a `subject_id` column.
- `liftover_intervals()` with an `rtracklayer` backend and a `crossmap`
  backend, plus `liftover_vcf()` for allele-aware variant liftover through
  CrossMap. Backends are registered with `register_liftover_backend()`.
- `ortholog_genes()` with an offline `babelgene` backend, registered with
  `register_ortholog_backend()`. Model-to-model pairs pivot through human.
  The backend accepts a `cache` file so repeated lookups skip babelgene.
- `TranslationResult` keeps mapped and unmapped features under one
  `.feature_id` key, for both coordinate and gene features.
  `translation_stats()` summarizes them.

## Internal

- Formatting with air, hooks with prek, lintr config, and CI on pull requests
  into `dev` and `main`.
