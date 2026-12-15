test_that("manifest_problems reports every kind of problem at once", {
  manifest <- data.frame(
    subject_id = c("R1", "R1", "R2", "r2", NA),
    species = "human",
    sex = c("F", "M", "M", "M", "F"),
    assay = "wes",
    sample_id = c("A1", "A2", "A2", "A3", "A4")
  )

  problems <- manifest_problems(manifest)

  expect_setequal(
    problems$check,
    c("missing_key", "case", "subject_conflict", "duplicate_sample")
  )
  conflict <- problems[problems$check == "subject_conflict", ]
  expect_equal(conflict$subject_id, "R1")
  expect_equal(conflict$column, "sex")
  expect_equal(conflict$detail, "values: F / M")
  duplicate <- problems[problems$check == "duplicate_sample", ]
  expect_equal(duplicate$sample_id, "A2")
  expect_equal(problems$row[problems$check == "missing_key"], 5L)
})

test_that("a missing required column stops the other checks", {
  problems <- manifest_problems(data.frame(subject_id = "R1"))

  expect_equal(problems$check, c("missing_column", "missing_column"))
  expect_equal(problems$column, c("assay", "sample_id"))
})

test_that("a clean manifest gives no rows, with the full set of columns", {
  problems <- manifest_problems(make_manifest())

  expect_equal(nrow(problems), 0)
  expect_named(
    problems,
    c("check", "row", "subject_id", "sample_id", "column", "detail")
  )
})

test_that("the options of validate_manifest apply", {
  manifest <- data.frame(
    subject_id = c("R1", "R1"),
    species = "human",
    sex = c("F", NA),
    assay = c("rna", "prot"),
    sample_id = c("P1", "P1")
  )

  expect_equal(
    nrow(manifest_problems(manifest, unique_by = c("assay", "sample_id"))),
    0
  )
  strict <- manifest_problems(
    manifest,
    missing_is_conflict = TRUE,
    allow_duplicates = TRUE
  )
  expect_equal(strict$check, "subject_conflict")
  expect_equal(strict$detail, "values: F / NA")
})

test_that("a duplicate under unique_by names the subjects of its assay only", {
  manifest <- data.frame(
    subject_id = c("R1", "R2", "R3"),
    species = "human",
    assay = c("rna", "rna", "prot"),
    sample_id = "P1"
  )

  problems <- manifest_problems(manifest, unique_by = c("assay", "sample_id"))

  expect_equal(problems$subject_id, "R1, R2")
  expect_equal(problems$detail, "repeats under assay, sample_id in assay rna")
  expect_error(
    validate_manifest(manifest, unique_by = c("assay", "sample_id")),
    "P1 in rna (subjects R1, R2)",
    fixed = TRUE
  )
})
