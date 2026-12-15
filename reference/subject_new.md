# Create a Subject object

Builds a
[Subject](https://www.samuelbharti.com/biocohort/reference/Subject.md)
object for one organism in a study. `subject_id` and `species` are
required; all other fields are optional.

## Usage

``` r
subject_new(
  subject_id,
  species,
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

  Character scalar with the subject id, at least one character long.

- species:

  Character scalar naming the species (e.g., "rat", "mouse", "human",
  "zebrafish"). Any value is allowed; it is stored lower-cased so that
  "Rat" and "rat" are the same species. Required.

- sex:

  Character scalar indicating biological sex (e.g., "M", "F"). Defaults
  to `NA`.

- strain:

  Character scalar for strain or breed designation. Defaults to `NA`.

- genotype:

  Character scalar describing the genetic background or modification
  (e.g., "WT", "KO"). Defaults to `NA`.

- cohort:

  Character scalar for cohort membership or treatment group. Defaults to
  `NA`.

- timepoint:

  Character scalar indicating study timepoint or collection date.
  Defaults to `NA`.

- notes:

  Character scalar for additional metadata or observations. Defaults to
  `NA`.

## Value

A Subject object with the species stored lower-cased.

## Details

`species` is a free-form value. It is trimmed and lower-cased, so a
study can group subjects by species without also matching on case. A
cohort keeps its subjects as rows of `subject_tbl`;
[`subject()`](https://www.samuelbharti.com/biocohort/reference/cohort-subject.md)
reads one row as a Subject.

## See also

[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md) for
managing groups of subjects

## Examples

``` r
# Create a rat subject
rat_subject <- subject_new(
  subject_id = "RAT001",
  species = "rat",
  sex = "M",
  strain = "Lewis",
  genotype = "WT",
  cohort = "Control"
)
print(rat_subject)
#> Subject <RAT001>: rat 

# Create a mouse subject
mouse_subject <- subject_new(
  subject_id = "MOUSE001",
  species = "mouse",
  sex = "F",
  strain = "C57BL/6",
  genotype = "KO"
)
print(mouse_subject)
#> Subject <MOUSE001>: mouse 
```
