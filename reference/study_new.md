# Create a Study object

Builds a
[Study](https://www.samuelbharti.com/biocohort/reference/Study.md) that
describes a research project: its id, title, hypotheses, aims, assay
types, and genome builds. A
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md) can
hold the Study in `cohort@study`.

## Usage

``` r
study_new(
  study_id,
  title,
  description = NA_character_,
  description_file = NULL,
  hypotheses = character(),
  aims = character(),
  assays = character(),
  genome_builds = list(),
  created_at = Sys.time(),
  tags = character(),
  extra = list()
)
```

## Arguments

- study_id:

  Character scalar with the study id, at least one character long.

- title:

  Character scalar with the study name or title, at least one character
  long.

- description:

  Character scalar with an optional longer description of the study
  purpose and design. Always read as plain text. Defaults to NA. Use
  `description_file` to read the text from a file instead.

- description_file:

  Optional path to a text file whose content becomes `description`. When
  given, `description` is ignored. Defaults to NULL.

- hypotheses:

  Character vector of research hypotheses. Defaults to none.

- aims:

  Character vector of research aims. Defaults to none.

- assays:

  Character vector of assay types used in the study (e.g., "WES",
  "snRNA-seq"). Defaults to none.

- genome_builds:

  Named list mapping species names to genome build versions (e.g.,
  `list(rat = "rn7", mouse = "mm10")`). Any species name and any build
  string are accepted. Defaults to an empty list.

- created_at:

  POSIXct timestamp for study creation. Defaults to the current time.

- tags:

  Character vector of tags for categorization. Defaults to none.

- extra:

  A named list of free-form metadata, such as a license or a citation.
  The package stores it and never reads it. Defaults to an empty list.

## Value

A Study object with the given metadata.

## Details

`study_id` and `title` are required; all other fields are optional.

`description` is always plain text, never a path. To store the content
of a README or protocol file, pass its path as `description_file`; the
file is read and its content becomes `description`. An error names the
path when the file does not exist.

## See also

[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md) for
combining studies with subject data

## Examples

``` r
# Example with multiple hypotheses and aims
study <- study_new(
  study_id = "STUDY001",
  title = "Cross-species genomics comparison",
  description = "Comparing rat and mouse genomes",
  hypotheses = c(
    "Orthologous genes show conserved expression patterns",
    "Disease genes are enriched in specific pathways"
  ),
  aims = c(
    "Map regulatory regions across species",
    "Identify conserved non-coding elements"
  ),
  assays = c("WES", "snRNA-seq"),
  genome_builds = list(rat = "rn7", mouse = "mm10", human = "hg38")
)
print(study)
#> Study <STUDY001>: Cross-species genomics comparison 
#>   Comparing rat and mouse genomes

# Example with a file as the description
readme <- tempfile(fileext = ".md")
writeLines("# My Study\n\nBackground and design.", readme)
study2 <- study_new(
  study_id = "STUDY002",
  title = "My Study",
  description_file = readme
)
study2@description
#> [1] "# My Study\n\nBackground and design."
```
