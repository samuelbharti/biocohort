# S7 Contrast class

A comparison a study chose to make: two groups of one column, with a
name and a direction. A cohort keeps its contrasts in a registry, and an
[AnalysisSpec](https://www.samuelbharti.com/biocohort/reference/AnalysisSpec.md)
with `level = "contrast"` loads one result file per registered contrast.

## Usage

``` r
Contrast(
  id = character(0),
  label = NA_character_,
  level = "subject",
  by = character(0),
  group_a = character(0),
  group_b = character(0)
)
```

## Arguments

- id:

  Character scalar naming the contrast, unique in a cohort. Used as the
  `{contrast_id}` path token, so keep it safe for a file name.

- label:

  Character scalar with a readable name. Optional.

- level:

  `"subject"` or `"sample"`: whether `by` is a column of `subject_tbl`
  or of `sample_map`.

- by:

  Character scalar naming the column that holds the groups.

- group_a:

  Character scalar, the group on the first side, such as the cases.
  Results read as `group_a` against `group_b`.

- group_b:

  Character scalar, the group on the second side, such as the controls.

## Value

A `Contrast` object.

## Details

Use
[`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md)
to build one, and
[`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md)
to add it to a cohort.

## See also

[`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md),
[`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md),
[`contrast_list()`](https://www.samuelbharti.com/biocohort/reference/contrast_list.md)

## Examples

``` r
Contrast(
  id = "ko_vs_wt", level = "subject", by = "genotype",
  group_a = "KO", group_b = "WT"
)
#> <biocohort::Contrast>
#>  @ id     : chr "ko_vs_wt"
#>  @ label  : chr NA
#>  @ level  : chr "subject"
#>  @ by     : chr "genotype"
#>  @ group_a: chr "KO"
#>  @ group_b: chr "WT"
```
