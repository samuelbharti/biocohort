# A study folder in git

A study collects two kinds of files. Small text files change by hand:
the study file, the manifest, and the record of each QC decision. Large
files come from pipelines and sit on a shared drive, which each machine
mounts at its own path. This article keeps the small files in git and
reaches the large ones through an environment variable, so one study
file works on a laptop and on the cluster. It also checks the study file
against the JSON Schema that ships with biocohort, before each commit
and in CI.

``` r

library(biocohort)
```

## The layout

``` text
mouse-study/                the git repository
  .env                      where the shared drive is on this machine, not in git
  .gitignore
  .pre-commit-config.yaml
  study.yaml
  manifest.csv
  qc_log.csv                written by write_study_yaml()
  schema/study.schema.json
  scripts/
/mnt/lab/mouse-study/       the shared drive, not in git
  results/
```

## A path that differs per machine

The manifest lists four RNA-seq samples from two mice. The study file
names the manifest and the results folder:

``` r

writeLines(
  c(
    "subject_id,species,genotype,assay,sample_id",
    "M1,mouse,WT,bulk_rna,S1",
    "M1,mouse,WT,bulk_rna,S2",
    "M2,mouse,KO,bulk_rna,S3",
    "M2,mouse,KO,bulk_rna,S4"
  ),
  "manifest.csv"
)
writeLines(
  c(
    "manifest: manifest.csv",
    "study:",
    "  study_id: MOUSE01",
    "  title: Knockout pilot",
    "paths:",
    "  results: ${STUDY_DATA}/results"
  ),
  "study.yaml"
)
```

`${STUDY_DATA}` names an environment variable. Each person sets it in a
`.env` file that git ignores, to the folder of the shared drive on their
machine, such as `STUDY_DATA=/mnt/lab/mouse-study`.

``` r

writeLines(paste0("STUDY_DATA=", lab_drive), ".env")
writeLines(".env", ".gitignore")
```

[`read_dotenv()`](https://www.samuelbharti.com/biocohort/reference/read_dotenv.md)
sets the variables of the file and prints none of the values.
[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
then fills in the path:

``` r

read_dotenv(".env")
cohort <- read_study_yaml("study.yaml")
fs::path_rel(cohort@paths$results, Sys.getenv("STUDY_DATA"))
#> results
```

A variable that is not set stops the read, so a script never runs
against a folder named `${STUDY_DATA}`:

``` r

Sys.unsetenv("STUDY_DATA")
read_study_yaml("study.yaml")
#> Error in `.expand_env()`:
#> ! The study file uses `STUDY_DATA`, which is not set.
#> ℹ Path: '${STUDY_DATA}/results'.
#> ℹ Set it, for example in .Renviron, and read the file again.
```

R also reads a `.Renviron` file from the folder it starts in, which sets
the variable with no call at all. A `.env` file has the advantage that
Python and Node.js tools read the same file.

## A QC decision as a line of text

Sample S3 failed the RNA integrity check.
[`cohort_qc()`](https://www.samuelbharti.com/biocohort/reference/cohort_qc.md)
flags it with the reason, and
[`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
writes the study again. With `env`, the path under the shared drive goes
back to the file as `${STUDY_DATA}/results` and not as this machine’s
folder:

``` r

cohort <- cohort_qc(
  cohort,
  ids = "S3",
  scope = "sample",
  action = "flag",
  reason = "RIN 4.1, under the cutoff of 6"
)
write_study_yaml(cohort, "study.yaml", relative = TRUE, env = "STUDY_DATA")
cat(readLines("study.yaml"), sep = "\n")
#> manifest: manifest.csv
#> study:
#>   study_id: MOUSE01
#>   title: Knockout pilot
#> paths:
#>   results: ${STUDY_DATA}/results
#> logs:
#>   qc: qc_log.csv
```

The decision lands in three text files. `manifest.csv` gains the
`qc_status` and `qc_reason` of S3, `qc_log.csv` gains a row, and
`study.yaml` gains the `logs:` key:

``` r

read.csv("qc_log.csv")[, c("scope", "id", "action", "reason")]
#>    scope id action                         reason
#> 1 sample S3   flag RIN 4.1, under the cutoff of 6
```

In a pull request the reviewer reads the flag and its reason in the
diff, and `git log -p qc_log.csv` later lists every decision with its
author and date.
[`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
writes the whole file again, so a comment typed into `study.yaml` by
hand is lost. Notes about the study belong in its `description`.

## A check before each commit

The JSON Schema of the study file ships with the package. Copy it into
the folder, so the check runs without R and with the same rules on every
machine:

``` r

dir.create("schema")
file.copy(
  system.file("schema", "study.schema.json", package = "biocohort"),
  "schema"
)
#> [1] TRUE
```

Copy it again after an update of biocohort. The
[check-jsonschema](https://github.com/python-jsonschema/check-jsonschema)
hook reads the schema and checks `study.yaml` whenever it changes. With
[prek](https://github.com/j178/prek) or pre-commit, the
`.pre-commit-config.yaml` is:

``` yaml
repos:
  - repo: https://github.com/python-jsonschema/check-jsonschema
    rev: 0.40.0
    hooks:
      - id: check-jsonschema
        name: check study.yaml
        files: ^study\.yaml$
        args: ["--schemafile", "schema/study.schema.json"]
```

A misspelled key then stops the commit. Here `paths` is typed as `path`:

``` text
check study.yaml.........................................................Failed
- hook id: check-jsonschema
- exit code: 1

  Schema validation errors were encountered.
    study.yaml::$: Additional properties are not allowed ('path' was unexpected)
```

The schema checks the shape of the file: its keys, the levels of an
analysis, the fields of a contrast. It does not open the manifest. That
is the job of the next check.

## The same checks in CI

A CI job has no shared drive, so the variable points to an empty folder.
[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
reads the manifest, the logs, and the dictionary, which are all in git,
and validates the cohort. It does not open the results.

``` yaml
name: study

on:
  pull_request:
  push:
    branches: [main]

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: r-lib/actions/setup-r@v2
      - name: Check the study file against the schema
        run: pipx run check-jsonschema --schemafile schema/study.schema.json study.yaml
      - name: Read the study in R
        env:
          STUDY_DATA: /tmp/no-data
        run: |
          Rscript -e 'install.packages(c("biocohort", "yaml"))'
          Rscript -e 'biocohort::read_study_yaml("study.yaml")'
```

A sample id typed twice, two sexes for one mouse, or a contrast on a
column that does not exist then fails the pull request before anyone
loads the data.
