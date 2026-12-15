# S7 Study class

An S7 class for the project-level metadata of a study: its id, title,
aims, assays, genome builds, and similar fields. Any organism and any
omics assay are allowed. A
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
holds one Study, or none, in `cohort@study`.

## Usage

``` r
Study(
  study_id = character(0),
  title = character(0),
  description = NA_character_,
  hypotheses = character(0),
  aims = character(0),
  assays = character(0),
  genome_builds = list(),
  created_at = Sys.time(),
  tags = character(0),
  extra = list()
)
```

## Arguments

- study_id:

  Character scalar with the study id.

- title:

  Character scalar with the study name or title.

- description:

  Character scalar with a longer description of the study purpose,
  design, or protocols. Defaults to `NA`.

- hypotheses:

  Character vector of research hypotheses. Defaults to none.

- aims:

  Character vector of research aims. Defaults to none.

- assays:

  Character vector of assay types used (e.g., "wes", "scrna"). Defaults
  to none.

- genome_builds:

  Named list mapping species to genome build versions, e.g.
  `list(rat = "rn7", mouse = "mm39", human = "hg38")`. Any species name
  and any build string are accepted. Defaults to an empty list.

- created_at:

  POSIXct timestamp for creation. Defaults to the time the object is
  built.

- tags:

  Character vector of tags for categorization. Defaults to none.

- extra:

  A named list of free-form metadata, such as a license or a citation.
  The package stores it and never reads it. Defaults to an empty list.

## Value

A `Study` object with the given properties.

## Details

Use
[`study_new()`](https://www.samuelbharti.com/biocohort/reference/study_new.md)
to construct Study objects with immediate validation. Construction also
validates `study_id` and `title` directly, so building a `Study` any
other way still enforces the two required fields.

Access properties via the `@` operator:

    study@study_id
    study@title
    study@description
    study@hypotheses
    study@aims
    study@assays
    study@genome_builds
    study@created_at
    study@tags
    study@extra

## See also

[`study_new()`](https://www.samuelbharti.com/biocohort/reference/study_new.md)
for object construction,
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md) for
the object that holds a Study with its subject data

## Examples

``` r
# The raw constructor; study_new() is the usual way in.
study <- Study(study_id = "PILOT", title = "Pilot study")
study@study_id
#> [1] "PILOT"
study@assays # empty until set
#> character(0)
```
