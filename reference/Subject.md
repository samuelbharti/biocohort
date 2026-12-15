# S7 Subject class

An S7 class for the metadata of one subject: one organism in a study, of
any species. A
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
keeps its subjects as rows of `cohort@subject_tbl`.
[`subject()`](https://www.samuelbharti.com/biocohort/reference/cohort-subject.md)
reads one row as a Subject.

## Usage

``` r
Subject(
  subject_id = character(0),
  species = character(0),
  sex = NA_character_,
  strain = NA_character_,
  genotype = NA_character_,
  cohort = NA_character_,
  timepoint = NA_character_,
  notes = NA_character_
)
```

## Arguments

- subject_id:

  Character scalar with the subject id.

- species:

  Character scalar naming the species. Any value is allowed;
  [`subject_new()`](https://www.samuelbharti.com/biocohort/reference/subject_new.md)
  stores it lower-cased.

- sex:

  Character scalar for biological sex (e.g., "M", "F"). Defaults to
  `NA`.

- strain:

  Character scalar for strain or breed designation. Defaults to `NA`.

- genotype:

  Character scalar for genetic background or modification (e.g., "WT",
  "KO"). Defaults to `NA`.

- cohort:

  Character scalar for cohort membership or treatment group. Defaults to
  `NA`.

- timepoint:

  Character scalar for study timepoint or collection date. Defaults to
  `NA`.

- notes:

  Character scalar for free-form annotations. Defaults to `NA`.

## Value

A `Subject` object with the given properties.

## Details

Use
[`subject_new()`](https://www.samuelbharti.com/biocohort/reference/subject_new.md)
to construct Subject objects; it lower-cases `species`. Construction
also validates that `subject_id` and `species` are present, so building
a `Subject` any other way still enforces the two required fields.

Access properties via the `@` operator:

    subject@subject_id
    subject@species
    subject@sex
    subject@strain
    subject@genotype
    subject@cohort
    subject@timepoint
    subject@notes

## See also

[`subject_new()`](https://www.samuelbharti.com/biocohort/reference/subject_new.md)
for object construction,
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md) for
managing groups of subjects

## Examples

``` r
# The raw constructor; subject_new() is the usual way in.
rat <- Subject(subject_id = "R1", species = "rat", sex = "F")
rat@species
#> [1] "rat"
rat@genotype # NA until set
#> [1] NA
```
