# RNA and protein from one study, with declared contrasts

Two cores measured the same mice. The genomics core sent a sheet of
RNA-seq samples, and the proteomics core sent its own sheet, with its
own columns. Both used the blood draw id as the sample id. This article
joins the two sheets into one cohort, sets the types of the columns,
declares the comparisons of the study, and builds the `colData` of a
DESeq2 run from them. The code runs in an empty project folder.

``` r

library(biocohort)
```

## Stacking the sheets

The RNA sheet has the genotype, the age, and the sequencing batch. The
protein sheet has the genotype and the sex, and a raw file per sample.
Neither sheet has an `assay` column.

``` r

writeLines(
  c(
    "subject_id,species,genotype,age_weeks,sample_id,batch,fastq_1",
    "M1,mouse,WT,12,D1,b1,fastq/D1_R1.fq.gz",
    "M2,mouse,WT,12,D2,b2,fastq/D2_R1.fq.gz",
    "M3,mouse,KO,13,D3,b1,fastq/D3_R1.fq.gz",
    "M4,mouse,KO,12,D4,b2,fastq/D4_R1.fq.gz"
  ),
  "rna_samples.csv"
)
writeLines(
  c(
    "subject_id,genotype,sex,sample_id,raw_file",
    "M1,WT,F,D1,raw/D1.raw",
    "M2,WT,M,D2,raw/D2.raw",
    "M3,KO,F,D3,raw/D3.raw",
    "M4,KO,M,D4,raw/D4.raw"
  ),
  "protein_samples.csv"
)
```

[`read_manifest()`](https://www.samuelbharti.com/biocohort/reference/read_manifest.md)
stacks the two files. The name of each path fills the `assay` column.
`unique_by` lets the draw id `D1` stand for one RNA sample and one
protein sample, and still stops a repeat inside one assay. `batch` and
`raw_file` vary per sample, so `sample_cols` keeps them in the sample
map.

``` r

parsed <- read_manifest(
  c(bulk_rna = "rna_samples.csv", proteomics = "protein_samples.csv"),
  sample_cols = c("batch", "raw_file"),
  unique_by = c("assay", "sample_id")
)
parsed$subject_tbl
#> # A tibble: 4 × 5
#>   subject_id species genotype age_weeks sex  
#>   <chr>      <chr>   <chr>    <chr>     <chr>
#> 1 M1         mouse   WT       12        F    
#> 2 M2         mouse   WT       12        M    
#> 3 M3         mouse   KO       13        F    
#> 4 M4         mouse   KO       12        M
parsed$sample_map
#> # A tibble: 8 × 7
#>   subject_id assay      sample_id role  fastq_1           batch raw_file  
#>   <chr>      <chr>      <chr>     <chr> <chr>             <chr> <chr>     
#> 1 M1         bulk_rna   D1        NA    fastq/D1_R1.fq.gz b1    NA        
#> 2 M2         bulk_rna   D2        NA    fastq/D2_R1.fq.gz b2    NA        
#> 3 M3         bulk_rna   D3        NA    fastq/D3_R1.fq.gz b1    NA        
#> 4 M4         bulk_rna   D4        NA    fastq/D4_R1.fq.gz b2    NA        
#> 5 M1         proteomics D1        NA    NA                NA    raw/D1.raw
#> 6 M2         proteomics D2        NA    NA                NA    raw/D2.raw
#> 7 M3         proteomics D3        NA    NA                NA    raw/D3.raw
#> 8 M4         proteomics D4        NA    NA                NA    raw/D4.raw
```

The protein sheet has no `species` and the RNA sheet has no `sex`. A
value that one sheet leaves out is taken from the other, so each mouse
gets one complete row. Two sheets that disagree, for example on a
genotype, would stop here with an error that names the mouse, the
column, and both files.

## Column types

Every value in a cohort is text. A column dictionary says what each
column holds, and the typed accessors apply it:

``` r

dictionary <- data.frame(
  column = c("genotype", "sex", "age_weeks"),
  type = c("string", "string", "number"),
  label = c("Genotype", "Sex", "Age"),
  unit = c(NA, NA, "weeks"),
  values = c("WT|KO", "F|M", NA)
)

cohort <- cohort_new(
  parsed$subject_tbl,
  parsed$sample_map,
  paths = list(results = "results"),
  dictionary = dictionary
)
cohort_dictionary(cohort)
#> # A tibble: 3 × 5
#>   column    type   label    unit  values
#>   <chr>     <chr>  <chr>    <chr> <chr> 
#> 1 genotype  string Genotype NA    WT|KO 
#> 2 sex       string Sex      NA    F|M   
#> 3 age_weeks number Age      weeks NA
subjects(cohort, typed = TRUE)
#> # A tibble: 4 × 5
#>   subject_id species genotype age_weeks sex  
#>   <chr>      <chr>   <fct>        <dbl> <fct>
#> 1 M1         mouse   WT              12 F    
#> 2 M2         mouse   WT              12 M    
#> 3 M3         mouse   KO              13 F    
#> 4 M4         mouse   KO              12 M
```

`genotype` and `sex` are now factors, with `WT` and `F` as the first
level, and `age_weeks` is a number. A value outside `WT|KO`, or an age
that is not a number, is an error when the cohort is built, so a typo in
a sheet does not reach the model.

## Declared contrasts

A contrast names two groups of one column. Registering it checks that
the column exists and holds both groups:

``` r

cohort <- contrast_register(
  cohort,
  contrast_new(
    id = "ko_vs_wt",
    label = "Knockout against wild type",
    by = "genotype",
    group_a = "KO",
    group_b = "WT"
  )
)
cohort <- contrast_register(
  cohort,
  contrast_new(id = "f_vs_m", by = "sex", group_a = "F", group_b = "M")
)
contrast_list(cohort)
#> # A tibble: 2 × 8
#>   id       label                      level   by     group_a group_b   n_a   n_b
#>   <chr>    <chr>                      <chr>   <chr>  <chr>   <chr>   <int> <int>
#> 1 ko_vs_wt Knockout against wild type subject genot… KO      WT          2     2
#> 2 f_vs_m   NA                         subject sex    F       M           2     2
```

## colData for DESeq2

[`as_coldata()`](https://www.samuelbharti.com/biocohort/reference/as_coldata.md)
returns one row per sample of an assay, with the subject columns joined
on and the sample ids as row names. With `samples`, the rows follow the
columns of the count matrix:

``` r

counts <- matrix(
  c(10L, 0L, 25L, 7L, 12L, 3L, 30L, 9L),
  nrow = 2,
  dimnames = list(c("Gene1", "Gene2"), c("D4", "D3", "D2", "D1"))
)

coldata <- as_coldata(
  cohort,
  assay = "bulk_rna",
  samples = colnames(counts),
  typed = TRUE
)
coldata
#>    subject_id    assay sample_id role           fastq_1 batch raw_file species
#> D4         M4 bulk_rna        D4 <NA> fastq/D4_R1.fq.gz    b2     <NA>   mouse
#> D3         M3 bulk_rna        D3 <NA> fastq/D3_R1.fq.gz    b1     <NA>   mouse
#> D2         M2 bulk_rna        D2 <NA> fastq/D2_R1.fq.gz    b2     <NA>   mouse
#> D1         M1 bulk_rna        D1 <NA> fastq/D1_R1.fq.gz    b1     <NA>   mouse
#>    genotype age_weeks sex
#> D4       KO        12   M
#> D3       KO        13   F
#> D2       WT        12   M
#> D1       WT        12   F
identical(rownames(coldata), colnames(counts))
#> [1] TRUE
```

Each registered contrast gives the `contrast` argument of
`DESeq2::results()`, so the comparisons in the code are the ones the
study declared. In this small example the batch follows the sex of each
mouse, so the design leaves batch out. The two-gene matrix stands in for
a real count matrix:

``` r

dds <- DESeq2::DESeqDataSetFromMatrix(
  counts,
  colData = coldata,
  design = ~ sex + genotype
)
dds <- DESeq2::DESeq(dds)

dir.create(file.path("results", "de"), recursive = TRUE)
for (ct in cohort@contrasts) {
  res <- DESeq2::results(dds, contrast = c(ct@by, ct@group_a, ct@group_b))
  out <- data.frame(gene = rownames(res), as.data.frame(res))
  write.csv(out, file.path("results", "de", paste0(ct@id, ".csv")), row.names = FALSE)
}
```

## Results by contrast

The loop writes one file per contrast. An analysis spec with
`level = "contrast"` reads them back through the `{contrast_id}` token.
The next chunk writes two small result files in place of the DESeq2 run:

``` r

dir.create(file.path("results", "de"), recursive = TRUE)
for (id in c("ko_vs_wt", "f_vs_m")) {
  write.csv(
    data.frame(gene = c("Gene1", "Gene2"), log2FoldChange = c(1.8, -0.2), padj = c(0.001, 0.9)),
    file.path("results", "de", paste0(id, ".csv")),
    row.names = FALSE
  )
}

de <- analysis_spec_new(
  name = "de",
  assay = "bulk_rna",
  level = "contrast",
  path_template = "{root}/de/{contrast_id}.csv",
  root_key = "results"
)
cohort <- analysis_register(cohort, de)
cohort <- load_analyses(cohort)
cohort@analyses$de
#> # A tibble: 4 × 4
#>   gene  log2FoldChange  padj contrast_id
#>   <chr>          <dbl> <dbl> <chr>      
#> 1 Gene1            1.8 0.001 ko_vs_wt   
#> 2 Gene2           -0.2 0.9   ko_vs_wt   
#> 3 Gene1            1.8 0.001 f_vs_m     
#> 4 Gene2           -0.2 0.9   f_vs_m
```

Each row carries its `contrast_id`, so one table holds every comparison
and filters to one with ordinary dplyr code.

## The study file

The contrasts, the dictionary, and the analysis spec are written with
the study, so the next person to open the folder sees the same
comparisons:

``` r

write_study_yaml(cohort, "study.yaml", relative = TRUE)
cat(readLines("study.yaml"), sep = "\n")
#> manifest: manifest.csv
#> sample_cols:
#> - batch
#> - raw_file
#> unique_by:
#> - assay
#> - sample_id
#> paths:
#>   results: results
#> contrasts:
#> - id: ko_vs_wt
#>   level: subject
#>   by: genotype
#>   group_a: KO
#>   group_b: WT
#>   label: Knockout against wild type
#> - id: f_vs_m
#>   level: subject
#>   by: sex
#>   group_a: F
#>   group_b: M
#> analyses:
#> - name: de
#>   assay: bulk_rna
#>   level: contrast
#>   format: csv
#>   path_template: '{root}/de/{contrast_id}.csv'
#>   root_key: results
#>   reader: readr::read_csv
#>   key_cols: contrast_id
#> dictionary: dictionary.csv
```
