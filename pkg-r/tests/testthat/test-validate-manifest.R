test_that("validate_manifest returns expected tables", {
  manifest <- data.frame(
    subject_id = c("S1", "S1", "S2"),
    species = c("rat", "rat", "rat"),
    assay = c("wes", "wes", "wes"),
    sample_id = c("T1", "N1", "T2"),
    role = c("tumor", "normal", "tumor"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_true(is.data.frame(result$subject_tbl))
  expect_true(is.data.frame(result$sample_map))
  expect_true(is.data.frame(result$completeness_tbl))
  expect_setequal(
    names(result),
    c("subject_tbl", "sample_map", "completeness_tbl")
  )
})

test_that("validate_manifest errors on missing required columns", {
  expect_error(
    validate_manifest(data.frame(subject_id = "S1")),
    "missing required columns"
  )
})

test_that("validate_manifest errors on non-data.frame input", {
  expect_error(validate_manifest("not a df"), "data.frame")
})

test_that("validate_manifest coerces keys to character", {
  manifest <- data.frame(
    subject_id = c(101, 102),
    assay = c("wes", "wes"),
    sample_id = c("T1", "T2"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_type(result$sample_map$subject_id, "character")
  expect_equal(result$sample_map$subject_id, c("101", "102"))
})

test_that("validate_manifest builds canonical long sample_map", {
  manifest <- data.frame(
    subject_id = c("S1", "S1", "S2"),
    species = c("rat", "rat", "rat"),
    assay = c("wes", "scrna", "atac"),
    sample_id = c("T1", "R1", "A1"),
    role = c("tumor", "tumor", NA),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_equal(
    names(result$sample_map),
    c("subject_id", "assay", "sample_id", "role")
  )
  expect_equal(nrow(result$sample_map), 3)
  expect_equal(result$sample_map$assay, c("wes", "scrna", "atac"))
})

test_that("validate_manifest defaults role to NA when absent", {
  manifest <- data.frame(
    subject_id = "S1",
    assay = "atac",
    sample_id = "A1",
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_true("role" %in% names(result$sample_map))
  expect_true(is.na(result$sample_map$role))
})

test_that("validate_manifest is assay-agnostic", {
  manifest <- data.frame(
    subject_id = c("S1", "S2", "S3", "S4", "S5"),
    assay = c("wgs", "wes", "atac", "bulk_rna", "scrna"),
    sample_id = c("a", "b", "c", "d", "e"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_equal(
    sort(unique(result$sample_map$assay)),
    sort(c("wgs", "wes", "atac", "bulk_rna", "scrna"))
  )
})

test_that("validate_manifest deduplicates subject metadata", {
  manifest <- data.frame(
    subject_id = c("S1", "S1", "S2"),
    species = c("rat", "rat", "mouse"),
    sex = c("M", "M", "F"),
    assay = c("wes", "scrna", "wes"),
    sample_id = c("T1", "R1", "T2"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_equal(nrow(result$subject_tbl), 2)
  expect_equal(names(result$subject_tbl)[1], "subject_id")
  expect_setequal(
    names(result$subject_tbl),
    c("subject_id", "species", "sex")
  )
  expect_false(
    any(c("assay", "sample_id", "role") %in% names(result$subject_tbl))
  )
})

test_that("validate_manifest errors on conflicting subject metadata", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    species = c("rat", "mouse"),
    assay = c("wes", "wes"),
    sample_id = c("T1", "N1"),
    stringsAsFactors = FALSE
  )

  expect_error(
    validate_manifest(manifest),
    "conflicting subject-level metadata"
  )
})

test_that("validate_manifest treats empty strings as missing keys", {
  manifest <- data.frame(
    subject_id = c("S1", ""),
    assay = c("wes", "wes"),
    sample_id = c("T1", "N1"),
    stringsAsFactors = FALSE
  )

  expect_error(validate_manifest(manifest), "missing")
})

test_that("validate_manifest errors on duplicate samples by default", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    assay = c("wes", "wes"),
    sample_id = c("T1", "T1"),
    stringsAsFactors = FALSE
  )

  expect_error(validate_manifest(manifest), "duplicate samples")
})

test_that("validate_manifest allows duplicates when allow_duplicates = TRUE", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    assay = c("wes", "wes"),
    sample_id = c("T1", "T1"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest, allow_duplicates = TRUE)
  expect_equal(nrow(result$sample_map), 2)
})

test_that("validate_manifest computes per-assay completeness", {
  manifest <- data.frame(
    subject_id = c("S1", "S1", "S1", "S2"),
    assay = c("wes", "wes", "scrna", "wes"),
    sample_id = c("T1", "N1", "R1", "T2"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_equal(
    names(result$completeness_tbl),
    c("subject_id", "assay", "n_samples")
  )
  ct <- result$completeness_tbl
  wes_s1 <- ct[ct$subject_id == "S1" & ct$assay == "wes", ]
  expect_equal(wes_s1$n_samples, 2L)
})

test_that("validate_manifest preserves roles in sample_map", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    assay = c("wes", "wes"),
    sample_id = c("T1", "N1"),
    role = c("tumor", "normal"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_equal(
    result$sample_map$role[result$sample_map$sample_id == "T1"],
    "tumor"
  )
  expect_equal(
    result$sample_map$role[result$sample_map$sample_id == "N1"],
    "normal"
  )
})

test_that("validate_manifest coerces every subject-level column to character", {
  manifest <- data.frame(
    subject_id = "S1",
    species = "rat",
    timepoint = 3,
    strain = factor("Lewis"),
    notes = NA,
    assay = "wes",
    sample_id = "T1",
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_type(result$subject_tbl$timepoint, "character")
  expect_type(result$subject_tbl$strain, "character")
  expect_equal(result$subject_tbl$strain, "Lewis")
  expect_true(is.na(result$subject_tbl$notes))
  expect_type(result$subject_tbl$notes, "character")
})

test_that("validate_manifest accepts any species value", {
  manifest <- data.frame(
    subject_id = "S1",
    species = "zebrafish",
    assay = "wes",
    sample_id = "T1",
    stringsAsFactors = FALSE
  )

  expect_no_error(validate_manifest(manifest))
})

test_that("validate_manifest lower-cases species", {
  manifest <- data.frame(
    subject_id = c("S1", "S2"),
    species = c("Rat", "rat"),
    assay = "wes",
    sample_id = c("T1", "T2"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_equal(result$subject_tbl$species, c("rat", "rat"))
})

test_that("validate_manifest fills a species column when given as an argument", {
  manifest <- data.frame(
    subject_id = "S1",
    assay = "wes",
    sample_id = "T1",
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest, species = "rat")

  expect_equal(result$subject_tbl$species, "rat")
})

test_that("validate_manifest does not override an existing species column", {
  manifest <- data.frame(
    subject_id = "S1",
    species = "mouse",
    assay = "wes",
    sample_id = "T1",
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest, species = "rat")

  expect_equal(result$subject_tbl$species, "mouse")
})

test_that("validate_manifest names the conflicting column in its error", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    species = c("rat", "mouse"),
    assay = c("wes", "wes"),
    sample_id = c("T1", "N1"),
    stringsAsFactors = FALSE
  )

  err <- expect_error(
    validate_manifest(manifest),
    "conflicting subject-level metadata"
  )
  expect_match(conditionMessage(err), "S1", fixed = TRUE)
  expect_match(conditionMessage(err), "species", fixed = TRUE)
})

test_that("validate_manifest rejects the same sample_id under two subjects", {
  manifest <- data.frame(
    subject_id = c("S1", "S2"),
    assay = c("wes", "wes"),
    sample_id = c("T1", "T1"),
    stringsAsFactors = FALSE
  )

  err <- expect_error(validate_manifest(manifest), "duplicate samples")
  expect_match(conditionMessage(err), "T1", fixed = TRUE)
  expect_match(conditionMessage(err), "S1", fixed = TRUE)
  expect_match(conditionMessage(err), "S2", fixed = TRUE)
})

test_that("validate_manifest names duplicate sample ids, not only a count", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    assay = c("wes", "wes"),
    sample_id = c("T1", "T1"),
    stringsAsFactors = FALSE
  )

  err <- expect_error(validate_manifest(manifest), "duplicate samples")
  expect_match(conditionMessage(err), "T1", fixed = TRUE)
})

test_that("validate_manifest keeps a recognized sample-level column without declaring it", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    assay = "wes",
    sample_id = c("T1", "N1"),
    role = c("tumor", "normal"),
    fastq_1 = c("t1_R1.fq.gz", "n1_R1.fq.gz"),
    fastq_2 = c("t1_R2.fq.gz", "n1_R2.fq.gz"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_true(all(c("fastq_1", "fastq_2") %in% names(result$sample_map)))
  expect_false(any(c("fastq_1", "fastq_2") %in% names(result$subject_tbl)))
  expect_equal(result$sample_map$fastq_1, c("t1_R1.fq.gz", "n1_R1.fq.gz"))
})

test_that("validate_manifest keeps a user column at the sample level via sample_cols", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    assay = "wes",
    sample_id = c("T1", "N1"),
    lane_note = c("lane 1", "lane 2"),
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest, sample_cols = "lane_note")

  expect_true("lane_note" %in% names(result$sample_map))
  expect_false("lane_note" %in% names(result$subject_tbl))
})

test_that("validate_manifest errors with a hint when an undeclared column varies per sample", {
  manifest <- data.frame(
    subject_id = c("S1", "S1"),
    assay = "wes",
    sample_id = c("T1", "N1"),
    lane_note = c("lane 1", "lane 2"),
    stringsAsFactors = FALSE
  )

  err <- expect_error(
    validate_manifest(manifest),
    "conflicting subject-level metadata"
  )
  expect_match(conditionMessage(err), "lane_note", fixed = TRUE)
  expect_match(conditionMessage(err), "sample_cols", fixed = TRUE)
})

test_that("validate_manifest puts sample_map key columns before extra ones", {
  manifest <- data.frame(
    subject_id = "S1",
    fastq_1 = "t1_R1.fq.gz",
    assay = "wes",
    sample_id = "T1",
    stringsAsFactors = FALSE
  )

  result <- validate_manifest(manifest)

  expect_equal(
    names(result$sample_map),
    c("subject_id", "assay", "sample_id", "role", "fastq_1")
  )
})

test_that("a missing subject value next to a given one is no conflict", {
  manifest <- data.frame(
    subject_id = c("R1", "R1", "R2"),
    species = "human",
    sex = c(NA, "F", "M"),
    assay = c("bulk_rna", "proteomics", "bulk_rna"),
    sample_id = c("A1", "P1", "A2")
  )

  result <- validate_manifest(manifest)

  expect_equal(result$subject_tbl$subject_id, c("R1", "R2"))
  expect_equal(result$subject_tbl$sex, c("F", "M"))
})

test_that("missing_is_conflict = TRUE keeps the strict check", {
  manifest <- data.frame(
    subject_id = c("R1", "R1"),
    species = "human",
    sex = c("F", NA),
    assay = c("bulk_rna", "proteomics"),
    sample_id = c("A1", "P1")
  )

  err <- expect_error(
    validate_manifest(manifest, missing_is_conflict = TRUE),
    "conflicting subject-level metadata"
  )
  expect_match(conditionMessage(err), "R1 (sex)", fixed = TRUE)
})

test_that("two given subject values are still a conflict", {
  manifest <- data.frame(
    subject_id = c("R1", "R1", "R1"),
    species = "human",
    sex = c("F", NA, "M"),
    assay = "wes",
    sample_id = c("A1", "A2", "A3")
  )

  expect_error(validate_manifest(manifest), "R1 (sex)", fixed = TRUE)
})

test_that("a subject with every value missing keeps NA", {
  manifest <- data.frame(
    subject_id = c("R1", "R1"),
    species = "human",
    sex = NA,
    assay = "wes",
    sample_id = c("A1", "A2")
  )

  result <- validate_manifest(manifest)

  expect_equal(nrow(result$subject_tbl), 1)
  expect_true(is.na(result$subject_tbl$sex))
})

test_that("read_manifest passes missing_is_conflict on", {
  path <- withr::local_tempfile(fileext = ".csv")
  writeLines(
    c(
      "subject_id,species,sex,assay,sample_id",
      "R1,rat,F,wes,T1",
      "R1,rat,,wes,N1"
    ),
    path
  )

  expect_equal(read_manifest(path)$subject_tbl$sex, "F")
  expect_error(
    read_manifest(path, missing_is_conflict = TRUE),
    "conflicting"
  )
})

test_that("the conflict hint matches the rule in force", {
  manifest <- data.frame(
    subject_id = c("R1", "R1"),
    species = "human",
    sex = c("F", NA),
    assay = "wes",
    sample_id = c("A1", "A2")
  )

  expect_error(
    validate_manifest(manifest, missing_is_conflict = TRUE),
    "or a value and a missing value"
  )
  manifest$sex[[2]] <- "M"
  expect_error(validate_manifest(manifest), "two different values")
})

test_that(".collapse_subjects keeps each column's type", {
  wide <- tibble::tibble(
    subject_id = c("R1", "R1", "R2"),
    age = c(NA, 34, 51),
    enrolled = c(TRUE, NA, FALSE)
  )

  out <- .collapse_subjects(wide)

  expect_equal(out$subject_id, c("R1", "R2"))
  expect_identical(out$age, c(34, 51))
  expect_identical(out$enrolled, c(TRUE, FALSE))
})

test_that("an id with a space at either end is an error", {
  manifest <- data.frame(
    subject_id = c("R1", "R1 "),
    species = "human",
    assay = "wes",
    sample_id = c("A1", "A2")
  )

  err <- expect_error(
    validate_manifest(manifest),
    "subject_id 'R1 '",
    fixed = TRUE
  )
  expect_no_match(conditionMessage(err), "case", fixed = TRUE)
})

test_that("ids and assays that differ only by case are an error", {
  manifest <- data.frame(
    subject_id = c("R1", "r1", "R2"),
    species = "human",
    assay = c("WES", "wes", "wes"),
    sample_id = c("A1", "A2", "A3")
  )

  err <- expect_error(validate_manifest(manifest), "spelled two ways")
  expect_match(conditionMessage(err), "subject_id R1 / r1", fixed = TRUE)
  expect_match(conditionMessage(err), "assay WES / wes", fixed = TRUE)
})

test_that("roles that differ only by case are an error", {
  manifest <- data.frame(
    subject_id = "R1",
    species = "human",
    assay = "wes",
    sample_id = c("A1", "A2"),
    role = c("Tumor", "tumor")
  )

  expect_error(validate_manifest(manifest), "role Tumor / tumor", fixed = TRUE)
})

test_that("unique_by lets a sample id repeat across assays only", {
  manifest <- data.frame(
    subject_id = c("R1", "R1"),
    species = "human",
    assay = c("bulk_rna", "proteomics"),
    sample_id = c("P01", "P01")
  )

  expect_error(validate_manifest(manifest), "unique_by")
  parsed <- validate_manifest(manifest, unique_by = c("assay", "sample_id"))
  expect_equal(parsed$sample_map$sample_id, c("P01", "P01"))

  manifest$assay <- "bulk_rna"
  expect_error(
    validate_manifest(manifest, unique_by = c("assay", "sample_id")),
    "duplicate samples"
  )
  expect_error(validate_manifest(manifest, unique_by = "assay"), "unique_by")
})

test_that("a repeated sample id round trips through the study YAML", {
  skip_if_not_installed("yaml")
  manifest <- data.frame(
    subject_id = c("R1", "R1"),
    species = "human",
    assay = c("bulk_rna", "proteomics"),
    sample_id = c("P01", "P01")
  )
  parsed <- validate_manifest(manifest, unique_by = c("assay", "sample_id"))
  cohort <- cohort_new(parsed$subject_tbl, parsed$sample_map)
  path <- file.path(withr::local_tempdir(), "study.yaml")

  write_study_yaml(cohort, path)
  back <- read_study_yaml(path)

  expect_equal(yaml::read_yaml(path)$unique_by, c("assay", "sample_id"))
  expect_equal(nrow(samples(back)), 2)
})

test_that("join_metadata asks for an assay when a sample id repeats", {
  manifest <- data.frame(
    subject_id = c("R1", "R1"),
    species = "human",
    assay = c("bulk_rna", "proteomics"),
    sample_id = c("P01", "P01")
  )
  parsed <- validate_manifest(manifest, unique_by = c("assay", "sample_id"))
  cohort <- cohort_new(parsed$subject_tbl, parsed$sample_map)
  counts <- data.frame(sample_id = "P01", value = 1)

  expect_error(join_metadata(counts, cohort), "Pass")
  expect_equal(nrow(join_metadata(counts, cohort, assay = "bulk_rna")), 1)
})

test_that("a numeric id is kept in full, not in scientific notation", {
  manifest <- data.frame(
    subject_id = c(100000, 2),
    species = "rat",
    assay = "wes",
    sample_id = c(1e6, 3)
  )
  parsed <- validate_manifest(manifest)
  expect_equal(parsed$subject_tbl$subject_id, c("100000", "2"))
  expect_equal(parsed$sample_map$sample_id, c("1000000", "3"))
  expect_equal(.as_chr_na(c(1.5, NA, 0.1)), c("1.5", NA, "0.1"))
  expect_equal(
    .as_chr_na(c(1234567890123456, 1234567890123457)),
    c("1234567890123456", "1234567890123457")
  )
})
