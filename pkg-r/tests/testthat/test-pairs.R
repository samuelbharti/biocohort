make_map <- function() {
  manifest <- data.frame(
    subject_id = c("S1", "S1", "S1", "S2", "S2"),
    assay = c("wes", "wes", "scrna", "wes", "wgs"),
    sample_id = c("T1", "N1", "R1", "N2", "WT1"),
    role = c("tumor", "normal", "tumor", "normal", "tumor"),
    stringsAsFactors = FALSE
  )
  validate_manifest(manifest)$sample_map
}

test_that("sample_pairs derives tumor/normal pairs per subject and assay", {
  pairs <- sample_pairs(make_map())

  expect_equal(
    names(pairs),
    c(
      "subject_id",
      "assay",
      "sample_id_a",
      "sample_id_b",
      "pair_id",
      "tumor_sample_id",
      "normal_sample_id"
    )
  )
  # Only S1 wes has both a tumor and a normal.
  expect_equal(nrow(pairs), 1)
  expect_equal(pairs$subject_id, "S1")
  expect_equal(pairs$assay, "wes")
  expect_equal(pairs$pair_id, "T1__N1")
})

test_that("sample_pairs drops subjects missing a role", {
  pairs <- sample_pairs(make_map())
  # S2 has only a normal (wes) and only a tumor (wgs): no complete pair.
  expect_false("S2" %in% pairs$subject_id)
})

test_that("sample_pairs enumerates all tumor x normal combinations", {
  map <- tibble::tibble(
    subject_id = c("S1", "S1", "S1"),
    assay = "wes",
    sample_id = c("T1", "T2", "N1"),
    role = c("tumor", "tumor", "normal")
  )

  pairs <- sample_pairs(map)
  expect_equal(nrow(pairs), 2)
  expect_setequal(pairs$pair_id, c("T1__N1", "T2__N1"))
})

test_that("sample_pairs restricts to requested assays", {
  map <- tibble::tibble(
    subject_id = c("S1", "S1", "S1", "S1"),
    assay = c("wes", "wes", "wgs", "wgs"),
    sample_id = c("T1", "N1", "WT1", "WN1"),
    role = c("tumor", "normal", "tumor", "normal")
  )

  expect_setequal(sample_pairs(map)$assay, c("wes", "wgs"))
  expect_equal(sample_pairs(map, assays = "wgs")$assay, "wgs")
})

test_that("sample_pairs supports custom role labels", {
  map <- tibble::tibble(
    subject_id = "S1",
    assay = "wes",
    sample_id = c("C1", "B1"),
    role = c("case", "control")
  )

  pairs <- sample_pairs(map, role_a = "case", role_b = "control")
  expect_equal(pairs$pair_id, "C1__B1")
})

test_that("sample_pairs joins ids with a custom separator", {
  pairs <- sample_pairs(make_map(), sep = "_vs_")
  expect_equal(pairs$pair_id, "T1_vs_N1")
  expect_equal(pairs$sample_id_a, "T1")
  expect_equal(pairs$sample_id_b, "N1")
})

test_that("sample_pairs rejects an empty separator", {
  expect_error(sample_pairs(make_map(), sep = ""), "sep")
})

test_that("sample_pairs returns empty result with correct columns", {
  map <- tibble::tibble(
    subject_id = "S1",
    assay = "scrna",
    sample_id = "R1",
    role = "tumor"
  )

  pairs <- sample_pairs(map)
  expect_equal(nrow(pairs), 0)
  expect_equal(
    names(pairs),
    c(
      "subject_id",
      "assay",
      "sample_id_a",
      "sample_id_b",
      "pair_id",
      "tumor_sample_id",
      "normal_sample_id"
    )
  )
})

test_that("sample_pairs errors on malformed input", {
  expect_error(sample_pairs("nope"), "data.frame")
  expect_error(
    sample_pairs(tibble::tibble(subject_id = "S1")),
    "missing required columns"
  )
})

test_that("sample_pairs pairs any two roles with neutral names", {
  map <- data.frame(
    subject_id = "R1",
    assay = "bulk_rna",
    sample_id = c("A1", "A2"),
    role = c("baseline", "day_1")
  )

  pairs <- sample_pairs(map, role_a = "day_1", role_b = "baseline")

  expect_equal(pairs$sample_id_a, "A2")
  expect_equal(pairs$sample_id_b, "A1")
  expect_equal(pairs$pair_id, "A2__A1")
})

test_that("the old role arguments still work, with a warning", {
  map <- data.frame(
    subject_id = "R1",
    assay = "wes",
    sample_id = c("T1", "N1"),
    role = c("case", "control")
  )

  expect_warning(
    expect_warning(
      pairs <- sample_pairs(map, tumor_role = "case", normal_role = "control"),
      "tumor_role"
    ),
    "normal_role"
  )
  expect_equal(pairs$tumor_sample_id, "T1")
  expect_warning(
    spec <- analysis_spec_new(
      name = "v",
      assay = "wes",
      level = "pair",
      tumor_role = "case"
    ),
    "role_a"
  )
  expect_equal(spec@role_a, "case")
})

test_that("pair templates resolve the new and the old tokens", {
  root <- withr::local_tempdir()
  manifest <- data.frame(
    subject_id = "R1",
    species = "human",
    assay = "wes",
    sample_id = c("T1", "N1"),
    role = c("tumor", "normal")
  )
  parsed <- validate_manifest(manifest)
  cohort <- cohort_new(
    parsed$subject_tbl,
    parsed$sample_map,
    paths = list(root = root)
  )
  build <- function(template) {
    spec <- analysis_spec_new(
      name = "v",
      assay = "wes",
      level = "pair",
      path_template = template,
      root_key = "root",
      reader = "read.csv"
    )
    basename(suppressWarnings(load_analysis(cohort, spec))$files$path)
  }

  expect_equal(build("{root}/{sample_id_a}_{sample_id_b}.csv"), "T1_N1.csv")
  expect_equal(
    build("{root}/{tumor_sample_id}_{normal_sample_id}.csv"),
    "T1_N1.csv"
  )
})

test_that("cohort_read moves the pair roles of a 0.1.x spec", {
  cohort <- make_cohort(n = 1)
  spec <- analysis_spec_new(
    name = "v",
    assay = "wes",
    level = "pair",
    role_a = "case",
    role_b = "control"
  )
  attr(spec, "tumor_role") <- "case"
  attr(spec, "normal_role") <- "control"
  attr(spec, "role_a") <- NULL
  attr(spec, "role_b") <- NULL
  attr(cohort, "registry") <- list(v = spec)
  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(list(format = 1L, biocohort_version = "0.1.1", cohort = cohort), path)

  back <- cohort_read(path)

  expect_equal(back@registry$v@role_a, "case")
  expect_equal(back@registry$v@role_b, "control")
})

test_that("an old and a new role argument together are an error", {
  map <- data.frame(
    subject_id = "R1",
    assay = "wes",
    sample_id = c("T1", "N1"),
    role = c("case", "control")
  )

  expect_error(
    sample_pairs(map, role_a = "case", tumor_role = "case"),
    "Both"
  )
  expect_error(
    analysis_spec_new(
      name = "v",
      assay = "wes",
      level = "pair",
      role_b = "control",
      normal_role = "control"
    ),
    "Both"
  )
})
