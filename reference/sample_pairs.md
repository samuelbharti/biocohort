# Derive sample pairs from a sample map

Builds paired sample combinations from a canonical long-format
`sample_map`: tumor and normal, case and control, day 1 and baseline, or
any two roles. Pairing is assay-agnostic. Within each `subject_id` x
`assay`, every sample with `role_a` is paired with every sample carrying
`role_b`.

## Usage

``` r
sample_pairs(
  sample_map,
  assays = NULL,
  role_a = "tumor",
  role_b = "normal",
  sep = "__",
  tumor_role = NULL,
  normal_role = NULL
)
```

## Arguments

- sample_map:

  A long-format sample map (e.g. from
  [`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)),
  with columns `subject_id`, `assay`, `sample_id`, and `role`. A
  Cohort's `sample_map` (i.e. `cohort@sample_map`) can be passed
  directly.

- assays:

  Optional character vector of assays to restrict pairing to. `NULL`
  (default) pairs within every assay present in `sample_map`.

- role_a:

  Character scalar naming the role on the first side of a pair, such as
  the tumor, the case, or the later time point. Default `"tumor"`.

- role_b:

  Character scalar naming the role on the second side of a pair, such as
  the normal, the control, or the baseline. Default `"normal"`.

- sep:

  Character scalar placed between the two sample ids in `pair_id`.
  Default `"__"`. Use the separator your pipeline puts in its file
  names.

- tumor_role, normal_role:

  Deprecated names of `role_a` and `role_b`. They still work in this
  release, with a warning.

## Value

A tibble with one row per derived pair and columns:

- `subject_id`: subject the pair belongs to.

- `assay`: assay the pair was derived within.

- `sample_id_a`: sample id of the `role_a` member.

- `sample_id_b`: sample id of the `role_b` member.

- `pair_id`: composite id, `paste0(sample_id_a, sep, sample_id_b)`.

- `tumor_sample_id`, `normal_sample_id`: the same ids under their old
  names. Deprecated; they will be removed in the next release.

Subjects lacking either role within an assay contribute no rows. When a
subject has more than one sample of `role_a` or `role_b` in an assay,
every `role_a` x `role_b` combination is returned.

## See also

[`validate_manifest()`](https://www.samuelbharti.com/biocohort/reference/validate_manifest.md)
for producing a `sample_map`

## Examples

``` r
manifest <- data.frame(
  subject_id = c("S1", "S1", "S1", "S2"),
  species = c("rat", "rat", "rat", "rat"),
  assay = c("wes", "wes", "scrna", "wes"),
  sample_id = c("T1", "N1", "R1", "N2"),
  role = c("tumor", "normal", "tumor", "normal"),
  stringsAsFactors = FALSE
)
parsed <- validate_manifest(manifest)

# S1 has a WES tumor/normal pair; S2 has only a normal, so it is dropped.
sample_pairs(parsed$sample_map)
#> # A tibble: 1 × 7
#>   subject_id assay sample_id_a sample_id_b pair_id tumor_sample_id
#>   <chr>      <chr> <chr>       <chr>       <chr>   <chr>          
#> 1 S1         wes   T1          N1          T1__N1  T1             
#> # ℹ 1 more variable: normal_sample_id <chr>

# Restrict to specific assays
sample_pairs(parsed$sample_map, assays = "wes")
#> # A tibble: 1 × 7
#>   subject_id assay sample_id_a sample_id_b pair_id tumor_sample_id
#>   <chr>      <chr> <chr>       <chr>       <chr>   <chr>          
#> 1 S1         wes   T1          N1          T1__N1  T1             
#> # ℹ 1 more variable: normal_sample_id <chr>

# Match a pipeline that names files tumor_vs_normal
sample_pairs(parsed$sample_map, sep = "_vs_")
#> # A tibble: 1 × 7
#>   subject_id assay sample_id_a sample_id_b pair_id  tumor_sample_id
#>   <chr>      <chr> <chr>       <chr>       <chr>    <chr>          
#> 1 S1         wes   T1          N1          T1_vs_N1 T1             
#> # ℹ 1 more variable: normal_sample_id <chr>

# The two roles named explicitly, here tumor against normal
sample_pairs(parsed$sample_map, role_a = "tumor", role_b = "normal")
#> # A tibble: 1 × 7
#>   subject_id assay sample_id_a sample_id_b pair_id tumor_sample_id
#>   <chr>      <chr> <chr>       <chr>       <chr>   <chr>          
#> 1 S1         wes   T1          N1          T1__N1  T1             
#> # ℹ 1 more variable: normal_sample_id <chr>
```
