# Register a contrast in a cohort

Adds a
[Contrast](https://www.samuelbharti.com/biocohort/reference/Contrast.md)
to the cohort's registry, after checking that its column exists and
holds both groups. A contrast with the same `id` is replaced.

## Usage

``` r
contrast_register(cohort, contrast)
```

## Arguments

- cohort:

  A [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
  object.

- contrast:

  A
  [Contrast](https://www.samuelbharti.com/biocohort/reference/Contrast.md)
  object.

## Value

A new
[Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md).

## See also

[`contrast_new()`](https://www.samuelbharti.com/biocohort/reference/contrast_new.md),
[`contrast_list()`](https://www.samuelbharti.com/biocohort/reference/contrast_list.md)

## Examples

``` r
data(example_cohort)
cohort <- contrast_register(
  example_cohort,
  contrast_new(
    id = "ko_vs_wt", by = "genotype", group_a = "KO", group_b = "WT"
  )
)
contrast_list(cohort)
#> # A tibble: 1 × 8
#>   id       label level   by       group_a group_b   n_a   n_b
#>   <chr>    <chr> <chr>   <chr>    <chr>   <chr>   <int> <int>
#> 1 ko_vs_wt NA    subject genotype KO      WT          1     3
```
