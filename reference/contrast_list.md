# List the contrasts registered in a cohort

List the contrasts registered in a cohort

## Usage

``` r
contrast_list(cohort)
```

## Arguments

- cohort:

  A [Cohort](https://www.samuelbharti.com/biocohort/reference/Cohort.md)
  object.

## Value

A tibble with one row per contrast: `id`, `label`, `level`, `by`,
`group_a`, `group_b`, and `n_a` and `n_b`, the number of subjects or
samples in each group now. No rows when none is registered.

## See also

[`contrast_register()`](https://www.samuelbharti.com/biocohort/reference/contrast_register.md)

## Examples

``` r
data(example_cohort)
contrast_list(example_cohort)
#> # A tibble: 0 × 8
#> # ℹ 8 variables: id <chr>, label <chr>, level <chr>, by <chr>, group_a <chr>,
#> #   group_b <chr>, n_a <int>, n_b <int>
```
