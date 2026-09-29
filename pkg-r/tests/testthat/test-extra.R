test_that("Study and AnalysisSpec keep free-form metadata in extra", {
  study <- study_new(
    study_id = "S",
    title = "T",
    extra = list(license = "CC-BY-4.0", citation = "Author A. 2020.")
  )
  spec <- analysis_spec_new(
    name = "v",
    assay = "wes",
    level = "cohort",
    extra = list(pipeline = "sarek 3.8")
  )

  expect_equal(study@extra$license, "CC-BY-4.0")
  expect_equal(spec@extra$pipeline, "sarek 3.8")
  expect_error(study_new("S", "T", extra = list("x")), "unique name")
})

test_that("the study YAML keeps extra in the round trip", {
  skip_if_not_installed("yaml")
  study <- study_new(
    study_id = "S",
    title = "T",
    extra = list(license = "CC-BY-4.0")
  )
  cohort <- make_cohort(study = study)
  spec <- analysis_spec_new(
    name = "v",
    assay = "wes",
    level = "cohort",
    extra = list(pipeline = "sarek 3.8")
  )
  cohort <- analysis_register(cohort, spec)
  path <- file.path(withr::local_tempdir(), "study.yaml")

  write_study_yaml(cohort, path)
  back <- read_study_yaml(path)

  expect_equal(back@study@extra, list(license = "CC-BY-4.0"))
  expect_equal(back@registry$v@extra, list(pipeline = "sarek 3.8"))
})

test_that("an unknown study key points to extra", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(
      manifest = "manifest.csv",
      study = list(study_id = "s", title = "t", license = "CC-BY-4.0")
    ),
    path
  )

  expect_error(read_study_yaml(path), "extra")
})

test_that("cohort_read gives an old study and spec an empty extra", {
  study <- study_new("S", "T")
  attr(study, "extra") <- NULL
  spec <- analysis_spec_new(name = "v", assay = "wes", level = "cohort")
  attr(spec, "extra") <- NULL
  cohort <- make_cohort()
  attr(cohort, "study") <- study
  attr(cohort, "registry") <- list(v = spec)
  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(list(format = 1L, biocohort_version = "0.1.1", cohort = cohort), path)

  back <- cohort_read(path)

  expect_equal(back@study@extra, list())
  expect_equal(back@registry$v@extra, list())
})
