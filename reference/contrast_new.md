# Create a Contrast object

Builds one declared comparison between two groups of a subject or sample
column.

## Usage

``` r
contrast_new(
  id,
  group_a,
  group_b,
  by,
  level = "subject",
  label = NA_character_
)
```

## Arguments

- id:

  Character scalar naming the contrast, unique in a cohort. Used as the
  `{contrast_id}` path token, so keep it safe for a file name.

- group_a:

  Character scalar, the group on the first side, such as the cases.
  Results read as `group_a` against `group_b`.

- group_b:

  Character scalar, the group on the second side, such as the controls.

- by:

  Character scalar naming the column that holds the groups.

- level:

  `"subject"` or `"sample"`: whether `by` is a column of `subject_tbl`
  or of `sample_map`.

- label:

  Character scalar with a readable name. Optional.

## Value

A
[Contrast](https://www.samuelbharti.com/biocohort/reference/Contrast.md)
object.

## See also

[`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md),
[`contrast_list()`](https://www.samuelbharti.com/biocohort/reference/contrast_list.md),
[`cohort_contrasts()`](https://www.samuelbharti.com/biocohort/reference/cohort_contrasts.md)

## Examples

``` r
contrast_new(
  id = "case_vs_control", label = "Case against control",
  by = "group", group_a = "case", group_b = "control"
)
#> <biocohort::Contrast>
#>  @ id     : chr "case_vs_control"
#>  @ label  : chr "Case against control"
#>  @ level  : chr "subject"
#>  @ by     : chr "group"
#>  @ group_a: chr "case"
#>  @ group_b: chr "control"
```
