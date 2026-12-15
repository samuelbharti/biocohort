test_that("read_study_yaml errors on a missing file", {
  skip_if_not_installed("yaml")
  expect_error(read_study_yaml(tempfile(fileext = ".yaml")), "not found")
})

test_that("read_study_yaml errors when manifest is missing", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(list(study = list(study_id = "S1", title = "T")), path)

  expect_error(read_study_yaml(path), "manifest")
})

test_that("read_study_yaml errors on an unknown top-level key by default", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(manifest = "manifest.csv", not_a_real_key = 1),
    path
  )

  expect_error(read_study_yaml(path), "not_a_real_key")
})

test_that("read_study_yaml(strict = FALSE) ignores unknown keys", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(manifest = "manifest.csv", pipeline_versions = list(sarek = "3.8")),
    path
  )

  cohort <- read_study_yaml(path, strict = FALSE)
  expect_true(S7::S7_inherits(cohort, Cohort))
})

test_that("read_study_yaml resolves the manifest path relative to the yaml file", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  sub <- file.path(dir, "data")
  dir.create(sub)
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(sub, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(list(manifest = "data/manifest.csv"), path)

  cohort <- read_study_yaml(path)
  expect_equal(nrow(cohort@subject_tbl), 1)
})

test_that("read_study_yaml builds a Study, sets paths, and fills species", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,assay,sample_id", "R1,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(
      study = list(
        study_id = "PILOT",
        title = "Example pilot",
        assays = c("wes", "scrna")
      ),
      manifest = "manifest.csv",
      species = "rat",
      paths = list(wes_root = "data/wes")
    ),
    path
  )

  cohort <- read_study_yaml(path)

  expect_equal(cohort@study@study_id, "PILOT")
  expect_equal(cohort@study@assays, c("wes", "scrna"))
  expect_equal(cohort@subject_tbl$species, "rat")
  expect_equal(
    cohort@paths$wes_root,
    as.character(fs::path(dir, "data", "wes"))
  )
})

test_that("read_study_yaml registers analyses", {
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
      analyses = list(
        list(
          name = "somatic_vars",
          assay = "wes",
          level = "pair",
          feature_type = "interval"
        )
      )
    ),
    path
  )

  cohort <- read_study_yaml(path)

  spec <- analysis_spec(cohort, "somatic_vars")
  expect_equal(spec@assay, "wes")
  expect_equal(spec@level, "pair")
  expect_equal(spec@feature_type, "interval")
})

test_that("read_study_yaml applies corrections before validating", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,genotype,assay,sample_id", "R1,rat,WT,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  writeLines(
    c(
      "level,id,column,value,reason",
      "subject,R1,genotype,KO,genotyping rerun"
    ),
    file.path(dir, "corrections.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(manifest = "manifest.csv", corrections = "corrections.csv"),
    path
  )

  cohort <- read_study_yaml(path)

  expect_equal(cohort@subject_tbl$genotype, "KO")
})

test_that("write_study_yaml and read_study_yaml round trip a cohort", {
  skip_if_not_installed("yaml")
  study <- study_new(
    study_id = "PILOT",
    title = "Example pilot",
    assays = c("wes", "scrna")
  )
  manifest <- data.frame(
    subject_id = c("R1", "R2"),
    species = "rat",
    genotype = c("WT", "KO"),
    assay = "wes",
    sample_id = c("T1", "T2"),
    role = "tumor",
    stringsAsFactors = FALSE
  )
  parsed <- validate_manifest(manifest)
  cohort <- cohort_new(
    parsed$subject_tbl,
    parsed$sample_map,
    study = study,
    paths = list(wes_root = "data/wes")
  )
  spec <- analysis_spec_new(
    name = "somatic_vars",
    assay = "wes",
    level = "pair",
    reader = "readr::read_tsv",
    key_cols = "pair_id",
    feature_type = "interval"
  )
  cohort <- analysis_register(cohort, spec)

  dir <- withr::local_tempdir()
  path <- file.path(dir, "study.yaml")
  write_study_yaml(cohort, path)

  expect_true(file.exists(path))
  expect_true(file.exists(file.path(dir, "manifest.csv")))

  reread <- read_study_yaml(path)

  expect_equal(reread@study@study_id, "PILOT")
  expect_equal(reread@study@assays, c("wes", "scrna"))
  expect_setequal(reread@subject_tbl$subject_id, c("R1", "R2"))
  expect_equal(
    reread@subject_tbl$genotype[reread@subject_tbl$subject_id == "R2"],
    "KO"
  )

  reread_spec <- analysis_spec(reread, "somatic_vars")
  expect_equal(reread_spec@feature_type, "interval")
  expect_equal(reread_spec@key_cols, "pair_id")
})

test_that("write_study_yaml checks its input", {
  skip_if_not_installed("yaml")
  expect_error(write_study_yaml("x", tempfile()), "must be a Cohort object")
})

test_that("write_study_yaml writes with a custom manifest name", {
  skip_if_not_installed("yaml")
  cohort <- make_cohort(n = 1)

  dir <- withr::local_tempdir()
  path <- file.path(dir, "study.yaml")
  write_study_yaml(cohort, path, manifest = "samples.tsv")

  expect_true(file.exists(file.path(dir, "samples.tsv")))
  doc <- yaml::read_yaml(path)
  expect_equal(doc$manifest, "samples.tsv")
})

# A cohort with one row in each of the three logs.
make_logged_cohort <- function() {
  manifest <- tibble::tibble(
    subject_id = c("R1", "R1", "R2"),
    species = "rat",
    age = c("30", "30", "50"),
    assay = "wes",
    sample_id = c("A1", "A2", "B1"),
    role = c("tumor", "normal", "tumor")
  )
  fixes <- tibble::tibble(
    level = "subject",
    id = "R2",
    column = "age",
    value = "55",
    reason = "entry typo"
  )
  corrected <- apply_corrections(manifest, fixes)
  parsed <- validate_manifest(corrected)
  cohort <- cohort_new(
    parsed$subject_tbl,
    parsed$sample_map,
    corrections = corrections_log(corrected)
  )
  cohort <- cohort_qc(cohort, "A2", "sample", "flag", "low depth")
  cohort_derive(
    cohort,
    name = "age_group",
    from = "age",
    cutoffs = c(young = 0, old = 40),
    level = "subject"
  )
}

test_that("the study YAML round trip keeps the three logs", {
  skip_if_not_installed("yaml")
  cohort <- make_logged_cohort()
  dir <- withr::local_tempdir()
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path)
  back <- read_study_yaml(path)

  doc <- yaml::read_yaml(path)
  expect_equal(
    doc$logs,
    list(
      qc = "qc_log.csv",
      derive = "derive_log.csv",
      corrections = "corrections_log.csv"
    )
  )
  expect_equal(back@qc$reason, "low depth")
  expect_equal(back@qc$previous_status, NA_character_)
  expect_equal(
    as.numeric(back@qc$timestamp),
    as.numeric(cohort@qc$timestamp),
    tolerance = 1
  )
  expect_equal(back@derived$cutoffs, cohort@derived$cutoffs)
  expect_identical(back@derived$n_derived, cohort@derived$n_derived)
  expect_equal(corrections_log(back), corrections_log(cohort))
})

test_that("logs are written next to a manifest in a subfolder", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  path <- file.path(dir, "study.yaml")

  write_study_yaml(make_logged_cohort(), path, manifest = "data/manifest.csv")

  expect_equal(yaml::read_yaml(path)$logs$qc, "data/qc_log.csv")
  expect_true(file.exists(file.path(dir, "data", "qc_log.csv")))
  expect_equal(nrow(qc_log(read_study_yaml(path))), 1)
})

test_that("a cohort with no log rows writes no logs key", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  path <- file.path(dir, "study.yaml")

  write_study_yaml(make_cohort(), path)

  expect_null(yaml::read_yaml(path)$logs)
})

test_that("read_study_yaml keeps the audit of an applied corrections file", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  writeLines(
    c("level,id,column,value,reason", "subject,R1,species,mouse,wrong sheet"),
    file.path(dir, "fixes.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(manifest = "manifest.csv", corrections = "fixes.csv"),
    path
  )

  log <- corrections_log(read_study_yaml(path))

  expect_equal(log$old_value, "rat")
  expect_equal(log$reason, "wrong sheet")
})

test_that("read_study_yaml rejects an unknown log", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(manifest = "manifest.csv", logs = list(audit = "audit.csv")),
    path
  )

  expect_error(read_study_yaml(path), "audit")
})

test_that("read_study_yaml names a log file that is missing", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(manifest = "manifest.csv", logs = list(qc = "qc_log.csv")),
    path
  )

  expect_error(read_study_yaml(path), "qc log file was not found")
})

test_that("read_study_yaml fills ${NAME} from the environment", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  data_dir <- file.path(dir, "store")
  dir.create(data_dir)
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(data_dir, "manifest.csv")
  )
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(
      manifest = "${BIOCOHORT_TEST_ROOT}/manifest.csv",
      paths = list(tables = "${BIOCOHORT_TEST_ROOT}/tables")
    ),
    path
  )
  withr::local_envvar(BIOCOHORT_TEST_ROOT = data_dir)

  cohort <- read_study_yaml(path)

  expect_equal(cohort@sample_map$sample_id, "T1")
  expect_equal(
    cohort@paths$tables,
    as.character(fs::path(data_dir, "tables"))
  )
})

test_that("read_study_yaml names an environment variable that is not set", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(manifest = "${BIOCOHORT_TEST_UNSET}/manifest.csv"),
    path
  )
  withr::local_envvar(BIOCOHORT_TEST_UNSET = NA)

  expect_error(read_study_yaml(path), "BIOCOHORT_TEST_UNSET")
})

test_that("read_study_yaml reads description_file next to the yaml file", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  writeLines(
    c("subject_id,species,assay,sample_id", "R1,rat,wes,T1"),
    file.path(dir, "manifest.csv")
  )
  writeLines("Design notes.", file.path(dir, "README.md"))
  path <- file.path(dir, "study.yaml")
  yaml::write_yaml(
    list(
      study = list(
        study_id = "S1",
        title = "T",
        description_file = "README.md"
      ),
      manifest = "manifest.csv"
    ),
    path
  )

  cohort <- withr::with_dir(tempdir(), read_study_yaml(path))

  expect_equal(cohort@study@description, "Design notes.")
})

test_that("write_study_yaml(relative = TRUE) writes paths relative to the file", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  results <- file.path(dir, "results", "wes")
  cohort <- make_cohort(paths = list(wes_root = results))
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path, relative = TRUE)

  expect_equal(yaml::read_yaml(path)$paths$wes_root, "results/wes")
  expect_equal(
    read_study_yaml(path)@paths$wes_root,
    as.character(fs::path_abs(results))
  )
})

test_that("relative paths read back with no .. or . in them", {
  skip_if_not_installed("yaml")
  root <- withr::local_tempdir()
  study_dir <- file.path(root, "study")
  dir.create(study_dir)
  raw <- file.path(root, "data", "raw")
  cohort <- make_cohort(paths = list(raw = raw, here = study_dir))
  path <- file.path(study_dir, "study.yaml")

  write_study_yaml(cohort, path, relative = TRUE)
  back <- read_study_yaml(path)

  expect_equal(yaml::read_yaml(path)$paths$raw, "../data/raw")
  expect_equal(back@paths$raw, as.character(fs::path_abs(raw)))
  expect_equal(back@paths$here, as.character(fs::path_abs(study_dir)))
})

test_that("a ${NAME} inside a variable's value is not expanded", {
  withr::local_envvar(LAB = "/lab/${RUN}-archive", RUN = "run7")

  expect_equal(.expand_env("${LAB}/${RUN}"), "/lab/${RUN}-archive/run7")
  expect_equal(.expand_env("${LAB}/x"), "/lab/${RUN}-archive/x")
})

test_that("write_study_yaml keeps stored paths as they are by default", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  results <- as.character(fs::path_abs(file.path(dir, "results")))
  cohort <- make_cohort(paths = list(wes_root = results))
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path)

  expect_equal(yaml::read_yaml(path)$paths$wes_root, results)
})

test_that("a path on another drive stays absolute", {
  skip_on_os(c("mac", "linux", "solaris"))
  expect_equal(.relative_to("Q:/data/tables", "C:/study"), "Q:/data/tables")
  expect_equal(.relative_to("C:/data/tables", "C:/study"), "../data/tables")
})

test_that("write_study_yaml(env =) writes a path under a variable", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  data <- withr::local_tempdir()
  withr::local_envvar(STUDY_DATA = data)
  cohort <- make_cohort(
    paths = list(
      wes_root = file.path(data, "results", "wes"),
      lab = data,
      local = file.path(dir, "tables")
    )
  )
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path, relative = TRUE, env = "STUDY_DATA")

  written <- yaml::read_yaml(path)$paths
  expect_equal(written$wes_root, "${STUDY_DATA}/results/wes")
  expect_equal(written$lab, "${STUDY_DATA}")
  expect_equal(written$local, "tables")
  expect_equal(
    read_study_yaml(path)@paths$wes_root,
    as.character(fs::path_abs(file.path(data, "results", "wes")))
  )
})

test_that("write_study_yaml(env =) errors on a variable that is not set", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  withr::local_envvar(STUDY_DATA = NA)
  cohort <- make_cohort(paths = list(wes_root = file.path(dir, "results")))

  expect_error(
    write_study_yaml(cohort, file.path(dir, "study.yaml"), env = "STUDY_DATA"),
    "STUDY_DATA"
  )
  expect_error(
    write_study_yaml(cohort, file.path(dir, "study.yaml"), env = "1BAD")
  )
})

test_that("a folder that only starts with the same letters does not match", {
  withr::local_envvar(STUDY_DATA = "/lab/data")
  expect_null(.under_env("/lab/data2/results", "STUDY_DATA", "/study"))
  expect_equal(
    .under_env("/lab/data/results", "STUDY_DATA", "/study"),
    "${STUDY_DATA}/results"
  )
})

test_that("sample_cols names only the columns the reader cannot place", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  df <- make_manifest()
  df$fastq_1 <- paste0(df$sample_id, ".fq.gz")
  df$batch <- c("b1", "b2", "b1", "b2")
  parsed <- validate_manifest(df, sample_cols = "batch")
  cohort <- cohort_new(parsed$subject_tbl, parsed$sample_map)
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path)

  expect_equal(yaml::read_yaml(path)$sample_cols, "batch")
  back <- read_study_yaml(path)
  expect_true(all(c("fastq_1", "batch") %in% names(back@sample_map)))
})

test_that("only a pair spec writes its roles and separator", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  cohort <- make_cohort(paths = list(res = dir))
  cohort <- analysis_register(
    cohort,
    analysis_spec_new(
      name = "counts",
      assay = "wes",
      level = "sample",
      path_template = "{root}/{sample_id}.tsv",
      root_key = "res"
    )
  )
  cohort <- analysis_register(
    cohort,
    analysis_spec_new(
      name = "somatic",
      assay = "wes",
      level = "pair",
      path_template = "{root}/{pair_id}.tsv",
      root_key = "res",
      pair_sep = "_vs_"
    )
  )
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path)

  specs <- yaml::read_yaml(path)$analyses
  names(specs) <- vapply(specs, `[[`, "", "name")
  expect_false(any(c("role_a", "role_b", "pair_sep") %in% names(specs$counts)))
  expect_equal(specs$somatic$pair_sep, "_vs_")
  expect_equal(specs$somatic$role_a, "tumor")
})

test_that("allow_duplicates round-trips through the study file", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  df <- make_manifest(n = 1, roles = "tumor")
  df <- rbind(df, df)
  parsed <- validate_manifest(df, allow_duplicates = TRUE)
  cohort <- cohort_new(parsed$subject_tbl, parsed$sample_map)
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path)

  expect_true(yaml::read_yaml(path)$allow_duplicates)
  expect_true("allow_duplicates: true" %in% readLines(path))
  expect_equal(nrow(read_study_yaml(path)@sample_map), 2)

  writeLines(c("manifest: manifest.csv", "allow_duplicates: maybe"), path)
  expect_error(read_study_yaml(path), "allow_duplicates")
})

test_that("a path with a URI scheme is kept as written", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  cohort <- make_cohort(paths = list(variants = "s3://lab-bucket/variants"))
  path <- file.path(dir, "study.yaml")

  write_study_yaml(cohort, path, relative = TRUE)

  expect_equal(yaml::read_yaml(path)$paths$variants, "s3://lab-bucket/variants")
  expect_equal(read_study_yaml(path)@paths$variants, "s3://lab-bucket/variants")
})

test_that("a relative variable value counts from the study folder", {
  skip_if_not_installed("yaml")
  root <- withr::local_tempdir()
  study_dir <- file.path(root, "study")
  dir.create(study_dir)
  withr::local_envvar(STUDY_DATA = "data")
  results <- file.path(study_dir, "data", "results")
  cohort <- make_cohort(paths = list(res = results))
  path <- file.path(study_dir, "study.yaml")

  withr::with_dir(root, write_study_yaml(cohort, path, env = "STUDY_DATA"))

  expect_equal(yaml::read_yaml(path)$paths$res, "${STUDY_DATA}/results")
  expect_equal(
    read_study_yaml(path)@paths$res,
    as.character(fs::path_abs(results))
  )
})
