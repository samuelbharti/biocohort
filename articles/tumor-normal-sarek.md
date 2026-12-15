# Tumor and normal exomes with nf-core/sarek

This article follows an exome study from the sequencing core’s sample
list to the results of [nf-core/sarek](https://nf-co.re/sarek). On the
way it fixes a mistake in the sample list and records why, writes the
sarek sample sheet, checks that every FASTQ file arrived, and reads the
contamination estimate of each tumor and normal pair back into the
cohort. The code runs in an empty project folder.

``` r

library(biocohort)
```

## The sample list

The core sends one row per sample. Patient P3 has a tumor only: the
library of the normal sample failed.

``` r

ids <- c("P1_T", "P1_N", "P2_T", "P2_N", "P3_T")
manifest <- data.frame(
  subject_id = c("P1", "P1", "P2", "P2", "P3"),
  species = "human",
  sex = c("F", "F", "M", "F", "M"),
  assay = "wes",
  sample_id = ids,
  role = c("tumor", "normal", "tumor", "normal", "tumor"),
  fastq_1 = file.path("fastq", paste0(ids, "_R1.fastq.gz")),
  fastq_2 = file.path("fastq", paste0(ids, "_R2.fastq.gz"))
)
write.csv(manifest, "core_samples.csv", row.names = FALSE)
```

[`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md)
would stop at the first problem.
[`manifest_problems()`](https://www.samuelbharti.com/biocohort/reference/manifest_problems.md)
lists all of them at once, which is easier to send back to the core:

``` r

raw <- readr::read_csv(
  "core_samples.csv",
  col_types = readr::cols(.default = "c")
)
manifest_problems(raw)
#> # A tibble: 1 × 6
#>   check              row subject_id sample_id column detail       
#>   <chr>            <int> <chr>      <chr>     <chr>  <chr>        
#> 1 subject_conflict    NA P2         NA        sex    values: M / F
```

The two samples of P2 disagree on sex. Coverage of chromosome Y in both
samples says male, so the normal sample’s row is wrong.

## A fix with a reason

The fix goes into a corrections file. `core_samples.csv` stays as the
core sent it, and the corrections file says what changed and why:

``` r

writeLines(
  c(
    "level,id,column,value,reason",
    "sample,P2_N,sex,M,chrY coverage in both samples of P2 says male"
  ),
  "corrections.csv"
)

fixed <- apply_corrections(raw, read_corrections("corrections.csv"))
parsed <- validate_manifest(fixed)

cohort <- cohort_new(
  parsed$subject_tbl,
  parsed$sample_map,
  paths = list(sarek = "results"),
  corrections = corrections_log(fixed)
)
cohort
#> 
#> ── Cohort
#> • 3 subjects (3 human)
#> • 5 samples (5 wes)
#> ℹ Extra sample columns: fastq_1, fastq_2
corrections_log(cohort)
#> # A tibble: 1 × 7
#>   level  id    column old_value new_value reason                          n_rows
#>   <chr>  <chr> <chr>  <chr>     <chr>     <chr>                            <int>
#> 1 sample P2_N  sex    F         M         chrY coverage in both samples …      1
```

The cohort keeps the corrections log. It is written out with the study
and read back with it, so the reason travels with the data.

## Pairs

[`sample_pairs()`](https://www.samuelbharti.com/biocohort/reference/sample_pairs.md)
builds the pairs from the roles. sarek names a pair
`<tumor>_vs_<normal>`, so `sep = "_vs_"` gives the same `pair_id`:

``` r

pairs <- sample_pairs(cohort@sample_map, sep = "_vs_")
pairs[, c("subject_id", "sample_id_a", "sample_id_b", "pair_id")]
#> # A tibble: 2 × 4
#>   subject_id sample_id_a sample_id_b pair_id     
#>   <chr>      <chr>       <chr>       <chr>       
#> 1 P1         P1_T        P1_N        P1_T_vs_P1_N
#> 2 P2         P2_T        P2_N        P2_T_vs_P2_N
completeness(cohort, wide = TRUE)
#> # A tibble: 3 × 2
#>   subject_id   wes
#>   <chr>      <int>
#> 1 P1             2
#> 2 P2             2
#> 3 P3             1
```

P3 has no pair. sarek runs its tumor alone, in tumor-only mode.

## The sarek sample sheet

The `nf-core/sarek` template turns `sex` into `XX` or `XY` and the tumor
role into `status = 1`:

``` r

sheet <- sample_sheet(cohort, template = "nf-core/sarek", path = "samplesheet.csv")
sheet
#> # A tibble: 5 × 7
#>   patient sex   status sample  lane fastq_1                fastq_2              
#>   <chr>   <chr>  <int> <chr>  <int> <chr>                  <chr>                
#> 1 P1      XX         1 P1_T       1 fastq/P1_T_R1.fastq.gz fastq/P1_T_R2.fastq.…
#> 2 P1      XX         0 P1_N       1 fastq/P1_N_R1.fastq.gz fastq/P1_N_R2.fastq.…
#> 3 P2      XY         1 P2_T       1 fastq/P2_T_R1.fastq.gz fastq/P2_T_R2.fastq.…
#> 4 P2      XY         0 P2_N       1 fastq/P2_N_R1.fastq.gz fastq/P2_N_R2.fastq.…
#> 5 P3      XY         1 P3_T       1 fastq/P3_T_R1.fastq.gz fastq/P3_T_R2.fastq.…
```

Before the run, check that the files exist. Here empty files stand in
for the FASTQ files, and the two files of P3 never arrived:

``` r

delivered <- setdiff(ids, "P3_T")
file.create(file.path("fastq", paste0(delivered, "_R1.fastq.gz")))
#> [1] TRUE TRUE TRUE TRUE
file.create(file.path("fastq", paste0(delivered, "_R2.fastq.gz")))
#> [1] TRUE TRUE TRUE TRUE

paths <- check_paths(cohort)
#> 3 paths not found. See the exists column.
paths[!paths$exists, ]
#> # A tibble: 3 × 5
#>   source     key   column  path                   exists
#>   <chr>      <chr> <chr>   <chr>                  <lgl> 
#> 1 sample_map P3_T  fastq_1 fastq/P3_T_R1.fastq.gz FALSE 
#> 2 sample_map P3_T  fastq_2 fastq/P3_T_R2.fastq.gz FALSE 
#> 3 paths      sarek NA      results                FALSE
```

The `results` folder is missing too. It appears when sarek runs.

Once the files are in place, the run takes the sheet as its input:

``` sh
nextflow run nf-core/sarek -r 3.12.0 -profile docker \
  --input samplesheet.csv --outdir results \
  --wes --intervals targets.bed \
  --tools mutect2 --genome GATK.GRCh38
```

## Reading the results back

For each pair, Mutect2 in sarek writes a contamination table to
`results/variant_calling/mutect2/<tumor>_vs_<normal>/`. The next chunk
writes two such tables, in the shape GATK gives them, in place of a real
run:

``` r

estimates <- c(P1_T_vs_P1_N = 0.012, P2_T_vs_P2_N = 0.081)
for (pair in names(estimates)) {
  dir <- file.path("results", "variant_calling", "mutect2", pair)
  dir.create(dir, recursive = TRUE)
  writeLines(
    c(
      "sample\tcontamination\terror",
      paste(sub("_vs_.*", "", pair), estimates[[pair]], 0.002, sep = "\t")
    ),
    file.path(dir, paste0(pair, ".mutect2.contamination.table"))
  )
}
```

An analysis spec says where those files are and how to read them. The
level is `pair`, so the template is filled once per pair:

``` r

contamination <- analysis_spec_new(
  name = "contamination",
  assay = "wes",
  level = "pair",
  format = "tsv",
  path_template = paste0(
    "{root}/variant_calling/mutect2/{pair_id}/",
    "{pair_id}.mutect2.contamination.table"
  ),
  root_key = "sarek",
  pair_sep = "_vs_"
)
cohort <- analysis_register(cohort, contamination)
cohort <- load_analyses(cohort)

cohort@analyses$contamination
#> # A tibble: 2 × 5
#>   sample contamination error subject_id pair_id     
#>   <chr>          <dbl> <dbl> <chr>      <chr>       
#> 1 P1_T           0.012 0.002 P1         P1_T_vs_P1_N
#> 2 P2_T           0.081 0.002 P2         P2_T_vs_P2_N
analysis_files(cohort)
#> $contamination
#> # A tibble: 2 × 7
#>   subject_id pair_id      path           exists  size modified            sha256
#>   <chr>      <chr>        <chr>          <lgl>  <dbl> <dttm>              <chr> 
#> 1 P1         P1_T_vs_P1_N results/varia… TRUE      44 2026-12-15 10:33:17 NA    
#> 2 P2         P2_T_vs_P2_N results/varia… TRUE      44 2026-12-15 10:33:17 NA
```

Every row now has its `subject_id` and `pair_id`, so the table joins to
the rest of the cohort.

## A QC flag from the results

The tumor of P2 is above 5% contamination. Flag it with the reason, and
keep it in the cohort so the decision stays visible:

``` r

high <- cohort@analyses$contamination$contamination > 0.05
tumors <- pairs$sample_id_a[
  pairs$pair_id %in% cohort@analyses$contamination$pair_id[high]
]

cohort <- cohort_qc(
  cohort,
  ids = tumors,
  scope = "sample",
  action = "flag",
  reason = "Mutect2 contamination above 5%"
)
qc_log(cohort)[, c("scope", "id", "action", "reason")]
#> # A tibble: 1 × 4
#>   scope  id    action reason                        
#>   <chr>  <chr> <chr>  <chr>                         
#> 1 sample P2_T  flag   Mutect2 contamination above 5%
samples(cohort)[, c("sample_id", "role", "qc_status", "qc_reason")]
#> # A tibble: 5 × 4
#>   sample_id role   qc_status qc_reason                     
#>   <chr>     <chr>  <chr>     <chr>                         
#> 1 P1_T      tumor  NA        NA                            
#> 2 P1_N      normal NA        NA                            
#> 3 P2_T      tumor  flagged   Mutect2 contamination above 5%
#> 4 P2_N      normal NA        NA                            
#> 5 P3_T      tumor  NA        NA
```

## Keeping the study

[`write_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/write_study_yaml.md)
writes the corrected manifest, the paths, the analysis spec, and both
logs into the project folder, next to `core_samples.csv` and
`corrections.csv`.
[`read_study_yaml()`](https://www.samuelbharti.com/biocohort/reference/read_study_yaml.md)
builds the same cohort from them next week, on another machine, or in a
scheduled job.

``` r

write_study_yaml(cohort, "study.yaml", relative = TRUE)
cat(readLines("study.yaml"), sep = "\n")
#> manifest: manifest.csv
#> paths:
#>   sarek: results
#> analyses:
#> - name: contamination
#>   assay: wes
#>   level: pair
#>   format: tsv
#>   path_template: '{root}/variant_calling/mutect2/{pair_id}/{pair_id}.mutect2.contamination.table'
#>   root_key: sarek
#>   reader: readr::read_tsv
#>   key_cols:
#>   - subject_id
#>   - pair_id
#>   role_a: tumor
#>   role_b: normal
#>   pair_sep: _vs_
#> logs:
#>   qc: qc_log.csv
#>   corrections: corrections_log.csv

again <- read_study_yaml("study.yaml")
qc_log(again)[, c("scope", "id", "action", "reason")]
#> # A tibble: 1 × 4
#>   scope  id    action reason                        
#>   <chr>  <chr> <chr>  <chr>                         
#> 1 sample P2_T  flag   Mutect2 contamination above 5%
```

[A study folder in
git](https://www.samuelbharti.com/biocohort/articles/study-folder.md)
shows how to keep that folder under version control and check it on
every commit.
