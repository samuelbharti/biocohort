# Package index

## Package

Package overview and entry point

- [`biocohort`](https://www.samuelbharti.com/biocohort/reference/biocohort-package.md)
  [`biocohort-package`](https://www.samuelbharti.com/biocohort/reference/biocohort-package.md)
  : biocohort: Cohort Objects for Subjects and Samples in Omics Studies

## Classes

S7 classes for study data structures

- [`Study()`](https://www.samuelbharti.com/biocohort/reference/Study.md)
  : S7 Study class
- [`Subject()`](https://www.samuelbharti.com/biocohort/reference/Subject.md)
  : S7 Subject class
- [`Cohort()`](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
  : S7 Cohort class
- [`AnalysisSpec()`](https://www.samuelbharti.com/biocohort/reference/AnalysisSpec.md)
  : S7 AnalysisSpec class
- [`example_cohort`](https://www.samuelbharti.com/biocohort/reference/example_cohort.md)
  : Example cohort

## Constructors

Create and validate objects

- [`study_new()`](https://www.samuelbharti.com/biocohort/reference/study_new.md)
  : Create a Study object
- [`subject_new()`](https://www.samuelbharti.com/biocohort/reference/subject_new.md)
  : Create a Subject object
- [`cohort_new()`](https://www.samuelbharti.com/biocohort/reference/cohort_new.md)
  : Create a Cohort object
- [`analysis_spec_new()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec_new.md)
  : Create an AnalysisSpec object

## Accessors

Read parts of a cohort

- [`subject()`](https://www.samuelbharti.com/biocohort/reference/cohort-subject.md)
  : Build one Subject from a cohort
- [`subjects()`](https://www.samuelbharti.com/biocohort/reference/subjects.md)
  : Read the subject table of a cohort
- [`samples()`](https://www.samuelbharti.com/biocohort/reference/samples.md)
  : Read the sample map of a cohort
- [`completeness()`](https://www.samuelbharti.com/biocohort/reference/completeness.md)
  : Per-assay sample counts for a cohort
- [`cohort_dictionary()`](https://www.samuelbharti.com/biocohort/reference/cohort_dictionary.md)
  : Read the column dictionary of a cohort
- [`cohort_filter()`](https://www.samuelbharti.com/biocohort/reference/cohort_filter.md)
  : Keep a subset of a cohort's subjects or assays
- [`cohort_bind()`](https://www.samuelbharti.com/biocohort/reference/cohort_bind.md)
  : Combine cohorts into one

## Quality control

Flag or drop subjects or samples, with an audit trail

- [`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
  : Flag or drop subjects or samples for quality control
- [`qc_log()`](https://www.samuelbharti.com/biocohort/reference/qc_log.md)
  : Read a cohort's QC log

## Groups and contrasts

Group subjects and enumerate pairwise comparisons

- [`cohort_groups()`](https://www.samuelbharti.com/biocohort/reference/cohort_groups.md)
  : Group a cohort's subjects by one or more columns
- [`cohort_contrasts()`](https://www.samuelbharti.com/biocohort/reference/cohort_contrasts.md)
  : Every pairwise contrast between a cohort's groups
- [`Contrast()`](https://www.samuelbharti.com/biocohort/reference/Contrast.md)
  : S7 Contrast class
- [`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md)
  : Create a Contrast object
- [`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md)
  : Register a contrast in a cohort
- [`contrast_list()`](https://www.samuelbharti.com/biocohort/reference/contrast_list.md)
  : List the contrasts registered in a cohort

## Derived columns

Bin a numeric column at named cutoffs, with provenance

- [`cohort_derive()`](https://www.samuelbharti.com/biocohort/reference/cohort_derive.md)
  : Derive a column from cutoffs on an existing numeric column
- [`derive_log()`](https://www.samuelbharti.com/biocohort/reference/derive_log.md)
  : Read a cohort's derive log

## Reading and writing

Read and write manifests and saved cohorts

- [`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md)
  : Read and validate a long-format manifest file
- [`read_manifest_csv()`](https://www.samuelbharti.com/biocohort/reference/read_manifest_csv.md)
  : Read and validate a long-format manifest CSV file
- [`manifest_from_wide()`](https://www.samuelbharti.com/biocohort/reference/manifest_from_wide.md)
  : Reshape a wide sample table into a long-format manifest
- [`write_manifest()`](https://www.samuelbharti.com/biocohort/reference/write_manifest.md)
  : Write a manifest or a cohort's tables to a delimited file
- [`cohort_save()`](https://www.samuelbharti.com/biocohort/reference/cohort_save.md)
  : Save a cohort to an RDS file
- [`cohort_read()`](https://www.samuelbharti.com/biocohort/reference/cohort_read.md)
  : Read a cohort saved with cohort_save()
- [`cohort_upgrade()`](https://www.samuelbharti.com/biocohort/reference/cohort_upgrade.md)
  : Upgrade a cohort made by an older version of biocohort

## Analysis registry

Register and list analyses

- [`analysis_register()`](https://www.samuelbharti.com/biocohort/reference/analysis_register.md)
  : Register an analysis specification in a cohort
- [`analysis_list()`](https://www.samuelbharti.com/biocohort/reference/analysis_list.md)
  : List registered analysis specifications
- [`analysis_spec()`](https://www.samuelbharti.com/biocohort/reference/analysis_spec.md)
  : Retrieve an analysis specification from registry

## Validation

Check a manifest or a cohort

- [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
  : Validate and structure a long-format sample manifest
- [`manifest_problems()`](https://www.samuelbharti.com/biocohort/reference/manifest_problems.md)
  : List every problem in a manifest as a table
- [`validate_cohort()`](https://www.samuelbharti.com/biocohort/reference/validate_cohort.md)
  : Validate a Cohort object

## Samples

Work with the sample map

- [`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
  : Derive sample pairs from a sample map

## Pipeline sample sheets

Write the sample sheet a pipeline expects, and check its file paths

- [`sample_sheet()`](https://www.samuelbharti.com/biocohort/reference/sample_sheet.md)
  : Write a pipeline sample sheet from a cohort
- [`sample_sheet_templates()`](https://www.samuelbharti.com/biocohort/reference/sample_sheet_templates.md)
  : List the built-in sample sheet templates
- [`check_paths()`](https://www.samuelbharti.com/biocohort/reference/check_paths.md)
  : Check that a cohort's file paths exist on disk

## Analysis loading

Read analysis feature tables from disk (experimental)

- [`load_analysis()`](https://www.samuelbharti.com/biocohort/reference/load_analysis.md)
  : Load an analysis's feature table from disk
- [`load_analyses()`](https://www.samuelbharti.com/biocohort/reference/load_analyses.md)
  : Load registered analyses into a cohort from disk
- [`analysis_files()`](https://www.samuelbharti.com/biocohort/reference/analysis_files.md)
  : Retrieve the files tables of a cohort's analyses

## Bridges

Carry cohort metadata into other analysis objects

- [`as_coldata()`](https://www.samuelbharti.com/biocohort/reference/as_coldata.md)
  : Build sample metadata for a count matrix
- [`join_metadata()`](https://www.samuelbharti.com/biocohort/reference/join_metadata.md)
  : Add cohort metadata to an analysis object

## Cross-species translation

Translate features across assemblies and species (experimental)

- [`translate()`](https://www.samuelbharti.com/biocohort/reference/translate.md)
  : Translate features (or a whole cohort) across species or assemblies
- [`orthologize()`](https://www.samuelbharti.com/biocohort/reference/orthologize.md)
  : Deprecated alias for translate()
- [`liftover_intervals()`](https://www.samuelbharti.com/biocohort/reference/liftover_intervals.md)
  : Liftover a set of genomic intervals across assemblies or species
- [`liftover_vcf()`](https://www.samuelbharti.com/biocohort/reference/liftover_vcf.md)
  : Liftover a VCF of variants with CrossMap (allele-aware)
- [`liftover_rtracklayer()`](https://www.samuelbharti.com/biocohort/reference/liftover_rtracklayer.md)
  : Liftover backend backed by rtracklayer
- [`liftover_crossmap()`](https://www.samuelbharti.com/biocohort/reference/liftover_crossmap.md)
  : Liftover backend backed by CrossMap
- [`register_liftover_backend()`](https://www.samuelbharti.com/biocohort/reference/register_liftover_backend.md)
  : Register a liftover backend
- [`liftover_backends()`](https://www.samuelbharti.com/biocohort/reference/liftover_backends.md)
  : List registered liftover backends
- [`ortholog_genes()`](https://www.samuelbharti.com/biocohort/reference/ortholog_genes.md)
  : Map gene-level features to orthologs in another species
- [`ortholog_babelgene()`](https://www.samuelbharti.com/biocohort/reference/ortholog_babelgene.md)
  : Ortholog backend backed by babelgene
- [`register_ortholog_backend()`](https://www.samuelbharti.com/biocohort/reference/register_ortholog_backend.md)
  : Register a gene-ortholog backend
- [`ortholog_backends()`](https://www.samuelbharti.com/biocohort/reference/ortholog_backends.md)
  : List registered ortholog backends
- [`translation_report()`](https://www.samuelbharti.com/biocohort/reference/translation_report.md)
  : Retrieve per-analysis translation results from a cohort
- [`TranslationResult()`](https://www.samuelbharti.com/biocohort/reference/TranslationResult.md)
  : Result of a cross-species or cross-assembly translation
- [`translation_stats()`](https://www.samuelbharti.com/biocohort/reference/translation_stats.md)
  : Summary statistics for a translation

## Project paths

Find the project root, build paths under it, and read a dotenv file

- [`project_root()`](https://www.samuelbharti.com/biocohort/reference/project_root.md)
  : Find the project root folder
- [`project_path()`](https://www.samuelbharti.com/biocohort/reference/project_path.md)
  : Build a path under the project root
- [`ensure_dir()`](https://www.samuelbharti.com/biocohort/reference/ensure_dir.md)
  : Create a folder when it is absent
- [`read_dotenv()`](https://www.samuelbharti.com/biocohort/reference/read_dotenv.md)
  : Read a dotenv file into the environment

## Corrections

Apply documented overrides to a manifest and keep an audit trail

- [`apply_corrections()`](https://www.samuelbharti.com/biocohort/reference/apply_corrections.md)
  : Apply documented corrections to a manifest
- [`corrections_log()`](https://www.samuelbharti.com/biocohort/reference/corrections_log.md)
  : Return the corrections log of a corrected manifest or a cohort
- [`read_corrections()`](https://www.samuelbharti.com/biocohort/reference/read_corrections.md)
  : Read a corrections table from a file

## Study configuration

Declare a study, its manifest, and its analyses in one YAML file

- [`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
  : Build a cohort from a study YAML file
- [`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
  : Write a cohort as a study YAML file
