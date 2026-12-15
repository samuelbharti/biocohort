# A cohort with a subject-level group column and one sample per subject.
contrast_cohort <- function() {
  make_cohort(
    n = 3,
    roles = "tumor",
    subject_cols = list(group = c("case", "control", "case"))
  )
}

test_that("contrast_register keeps a declared contrast", {
  cohort <- contrast_register(
    contrast_cohort(),
    contrast_new(
      id = "case_vs_control",
      label = "Case against control",
      by = "group",
      group_a = "case",
      group_b = "control"
    )
  )

  listed <- contrast_list(cohort)
  expect_equal(listed$id, "case_vs_control")
  expect_equal(listed$n_a, 2L)
  expect_equal(listed$n_b, 1L)
})

test_that("a contrast on a sample column works at the sample level", {
  cohort <- make_cohort(n = 2, roles = c("tumor", "normal"))
  cohort <- contrast_register(
    cohort,
    contrast_new(
      id = "t_vs_n",
      by = "role",
      level = "sample",
      group_a = "tumor",
      group_b = "normal"
    )
  )

  expect_equal(contrast_list(cohort)$n_a, 2L)
})

test_that("contrast_register checks the column and the groups", {
  cohort <- contrast_cohort()

  expect_error(
    contrast_register(
      cohort,
      contrast_new("x", by = "role", group_a = "tumor", group_b = "normal")
    ),
    "not a subject-level column"
  )
  expect_error(
    contrast_register(
      cohort,
      contrast_new("x", by = "group", group_a = "case", group_b = "sham")
    ),
    "sham"
  )
  expect_error(
    contrast_new("x", by = "group", group_a = "case", group_b = "case"),
    "must differ"
  )
})

test_that("a contrast-level spec loads one file per contrast", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "de"))
  write.csv(
    data.frame(gene = "TP53", log2fc = 1.5),
    file.path(root, "de", "case_vs_control.csv"),
    row.names = FALSE
  )
  cohort <- contrast_cohort()
  cohort@paths <- list(rna_root = root)
  cohort <- contrast_register(
    cohort,
    contrast_new(
      "case_vs_control",
      by = "group",
      group_a = "case",
      group_b = "control"
    )
  )
  spec <- analysis_spec_new(
    name = "de_results",
    assay = "wes",
    level = "contrast",
    path_template = "{root}/de/{contrast_id}.csv",
    root_key = "rna_root"
  )

  loaded <- load_analysis(cohort, spec)

  expect_equal(loaded$data$contrast_id, "case_vs_control")
  expect_equal(spec@key_cols, "contrast_id")
})

test_that("contrasts survive the study YAML round trip", {
  skip_if_not_installed("yaml")
  cohort <- contrast_register(
    contrast_cohort(),
    contrast_new(
      "case_vs_control",
      by = "group",
      group_a = "case",
      group_b = "control",
      label = "Case against control"
    )
  )
  path <- file.path(withr::local_tempdir(), "study.yaml")

  write_study_yaml(cohort, path)
  back <- read_study_yaml(path)

  expect_equal(contrast_list(back), contrast_list(cohort))
})

test_that("a contrast whose group a filter emptied reads back with a warning", {
  skip_if_not_installed("yaml")
  cohort <- contrast_register(
    contrast_cohort(),
    contrast_new(
      "case_vs_control",
      by = "group",
      group_a = "case",
      group_b = "control"
    )
  )
  cases <- cohort@subject_tbl$subject_id[cohort@subject_tbl$group == "case"]
  cohort <- cohort_filter(cohort, subject_ids = cases)
  path <- file.path(withr::local_tempdir(), "study.yaml")
  write_study_yaml(cohort, path)

  expect_warning(back <- read_study_yaml(path), "not in the data")
  expect_equal(contrast_list(back)$id, "case_vs_control")
  expect_error(
    contrast_register(back, back@contrasts$case_vs_control),
    "not in the data"
  )
})
