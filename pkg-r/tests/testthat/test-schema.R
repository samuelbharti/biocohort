# The JSON Schema in inst/schema describes what read_study_yaml() accepts.
# These tests compare it with the code, so a new key or argument cannot be
# added in one place and forgotten in the other.

read_schema <- function() {
  path <- system.file("schema", "study.schema.json", package = "biocohort")
  jsonlite::read_json(path)
}

# The arguments of `fn` that have no default value.
required_args <- function(fn) {
  args <- formals(fn)
  names(args)[vapply(args, identical, logical(1), quote(expr = ))]
}

test_that("the schema lists every top-level key of the study file", {
  skip_if_not_installed("jsonlite")
  schema <- read_schema()

  expect_setequal(names(schema$properties), .study_yaml_keys)
  expect_equal(unlist(schema$required), "manifest")
  expect_false(schema$additionalProperties)
})

test_that("the study block matches study_new()", {
  skip_if_not_installed("jsonlite")
  study <- read_schema()$`$defs`$study

  expect_setequal(
    names(study$properties),
    setdiff(names(formals(study_new)), "created_at")
  )
  expect_setequal(unlist(study$required), required_args(study_new))
})

test_that("an analyses entry matches analysis_spec_new()", {
  skip_if_not_installed("jsonlite")
  analysis <- read_schema()$`$defs`$analysis

  expect_setequal(names(analysis$properties), names(formals(analysis_spec_new)))
  expect_setequal(unlist(analysis$required), required_args(analysis_spec_new))
  expect_setequal(unlist(analysis$properties$level$enum), .analysis_levels)
})

test_that("a contrasts entry matches contrast_new()", {
  skip_if_not_installed("jsonlite")
  contrast <- read_schema()$`$defs`$contrast

  expect_setequal(names(contrast$properties), names(formals(contrast_new)))
  expect_setequal(unlist(contrast$required), required_args(contrast_new))
})

test_that("the logs block lists every log kind", {
  skip_if_not_installed("jsonlite")
  logs <- read_schema()$`$defs`$logs

  expect_setequal(names(logs$properties), .log_kinds)
})

test_that("read_study_yaml rejects created_at in the study block", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(
      study = list(study_id = "S1", title = "T", created_at = "2026-01-01"),
      manifest = "manifest.csv"
    ),
    path
  )

  expect_error(read_study_yaml(path), "created_at")
})
