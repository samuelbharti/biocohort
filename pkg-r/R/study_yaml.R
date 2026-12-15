.study_yaml_keys <- c(
  "study",
  "manifest",
  "sample_cols",
  "unique_by",
  "allow_duplicates",
  "species",
  "paths",
  "corrections",
  "analyses",
  "logs",
  "dictionary",
  "contrasts"
)

#' Build a cohort from a study YAML file
#'
#' Reads a study, its manifest, its file paths, and its registered analyses
#' from one YAML file, and returns a ready-to-use [Cohort]. This turns the
#' handful of calls a study's setup script usually makes (`study_new()`,
#' `read_manifest()`, `cohort_new()`, one `analysis_spec_new()` per analysis)
#' into one function call and one file to edit.
#'
#' @param path Path to the study YAML file.
#' @param strict Logical. When `TRUE` (default), an unknown top-level key
#'   is an error. Set `FALSE` to read a `study:` block out of a larger
#'   configuration file that has other keys of its own.
#'
#' @return A [Cohort] built from the file.
#'
#' @details
#' The file has these top-level keys, all optional except `manifest`:
#'
#' - `study`: fields for [study_new()] (`study_id`, `title`, `description`,
#'   `hypotheses`, `aims`, `assays`, `genome_builds`, `tags`, `extra`). Put
#'   free-form metadata, such as a license or a citation, under `extra`; any
#'   other unknown key is an error.
#' - `manifest`: path to the manifest file, read with [read_manifest()].
#'   Required. For several files, a list of entries, each with a `path` and
#'   an optional `assay` that fills the `assay` column of a file that has
#'   none. The files are stacked as [read_manifest()] stacks them.
#' - `sample_cols`: extra sample-level columns, passed to
#'   [validate_manifest()].
#' - `species`: fills a `species` column when the manifest has none.
#' - `unique_by`: passed to [validate_manifest()]. `[assay, sample_id]` lets
#'   a sample id repeat across assays.
#' - `allow_duplicates`: `true` lets a sample id repeat within an assay, as
#'   in [validate_manifest()]. Defaults to `false`.
#' - `paths`: a map of root name to path, stored as `cohort@paths`.
#' - `corrections`: path to a corrections file, applied to the manifest with
#'   [apply_corrections()] before it is validated.
#' - `analyses`: a list of [analysis_spec_new()] field sets, one per
#'   registered analysis.
#' - `contrasts`: a list of [contrast_new()] field sets, one per declared
#'   contrast.
#' - `dictionary`: path to a CSV file with the column dictionary, with the
#'   columns `column`, `type`, `label`, `unit`, and `values` (see
#'   [cohort_dictionary()]).
#' - `logs`: a map with up to three keys, `qc`, `derive`, and `corrections`,
#'   each the path of a CSV file that [write_study_yaml()] wrote. They fill
#'   [qc_log()], [derive_log()], and [corrections_log()].
#'
#' Every path (`manifest`, an entry of `paths`, `corrections`, `dictionary`,
#' an entry of `logs`, and `description_file` in the `study` block) is
#' resolved relative to the YAML file's own directory unless it is already
#' absolute. A path can name an environment variable as `${NAME}`, for
#' example `${STUDY_ROOT}/tables`. The variable is read when the file is
#' read, and a variable that is not set, or is empty, is an error. This
#' keeps one study file usable on machines that store the data in
#' different places.
#'
#' The corrections log of a `corrections` file is kept in the cohort, after
#' the corrections log read from `logs`, so [corrections_log()] shows both.
#'
#' A JSON Schema for the file ships with the package, so a study file can be
#' checked without R, for example in a commit hook or from Python. Find it
#' with `system.file("schema", "study.schema.json", package = "biocohort")`.
#' The manifest format is described next to it, in `manifest.md`.
#'
#' @examplesIf requireNamespace("yaml", quietly = TRUE)
#' dir <- tempfile()
#' dir.create(dir)
#' writeLines(
#'   c(
#'     "subject_id,species,assay,sample_id,role",
#'     "R1,rat,wes,T1,tumor",
#'     "R1,rat,wes,N1,normal"
#'   ),
#'   file.path(dir, "manifest.csv")
#' )
#' writeLines(
#'   c(
#'     "study:",
#'     "  study_id: PILOT",
#'     "  title: Example pilot",
#'     "manifest: manifest.csv"
#'   ),
#'   file.path(dir, "study.yaml")
#' )
#'
#' cohort <- read_study_yaml(file.path(dir, "study.yaml"))
#' cohort
#'
#' @seealso [write_study_yaml()], [read_manifest()], [cohort_new()]
#' @export
read_study_yaml <- function(path, strict = TRUE) {
  .require_yaml()
  checkmate::assert_string(path, min.chars = 1)
  checkmate::assert_flag(strict)
  if (!fs::file_exists(path)) {
    cli::cli_abort("Study file not found: {.path {path}}.")
  }

  doc <- yaml::read_yaml(path)
  if (strict) {
    unknown <- setdiff(names(doc), .study_yaml_keys)
    if (length(unknown) > 0) {
      known_keys <- .study_yaml_keys
      cli::cli_abort(
        c(
          "{.path {path}} has unknown top-level key{?s}: {.field {unknown}}.",
          "i" = "Known keys: {.field {known_keys}}.",
          "i" = "Pass `strict = FALSE` to ignore keys this reader does not use."
        )
      )
    }
  }
  if (is.null(doc$manifest)) {
    cli::cli_abort(
      "{.path {path}} is missing the required {.field manifest} key."
    )
  }

  base_dir <- fs::path_dir(fs::path_abs(path))
  manifest <- .read_study_manifest(doc, base_dir)
  parsed <- manifest$parsed

  study <- if (!is.null(doc$study)) {
    fields <- .check_fields(doc$study, study_new, "study", skip = "created_at")
    if (!is.null(fields$description_file)) {
      fields$description_file <- as.character(
        .study_path(fields$description_file, base_dir)
      )
    }
    do.call(study_new, fields)
  } else {
    NULL
  }
  cohort_paths <- if (!is.null(doc$paths)) {
    lapply(doc$paths, function(p) as.character(.study_path(p, base_dir)))
  } else {
    list()
  }

  cohort <- cohort_new(
    subject_tbl = parsed$subject_tbl,
    sample_map = parsed$sample_map,
    study = study,
    paths = cohort_paths,
    dictionary = .read_study_dictionary(doc$dictionary, base_dir)
  )
  cohort <- .read_study_logs(cohort, doc$logs, base_dir, manifest$corrections)

  for (contrast_doc in doc$contrasts %||% list()) {
    fields <- .check_fields(contrast_doc, contrast_new, "contrasts entry")
    contrast <- do.call(contrast_new, fields)
    cohort <- .add_contrast(cohort, contrast, missing_group = "warn")
  }
  for (spec_doc in doc$analyses %||% list()) {
    fields <- .check_fields(spec_doc, analysis_spec_new, "analyses entry")
    cohort <- analysis_register(cohort, do.call(analysis_spec_new, fields))
  }
  cohort
}

# Read the manifest files, apply corrections if named, and validate.
# Returns the validate_manifest() result and the corrections log of the
# corrections applied.
.read_study_manifest <- function(doc, base_dir) {
  paths <- .study_manifest_paths(doc$manifest, base_dir)
  raw <- .read_manifest_files(paths)

  if (!is.null(doc$corrections)) {
    corrections_path <- .study_path(doc$corrections, base_dir)
    raw <- apply_corrections(raw, read_corrections(corrections_path))
  }
  if (length(paths) > 1) {
    .check_file_conflicts(raw, doc$sample_cols, doc$species)
    raw$.manifest_file <- NULL
  }

  list(
    parsed = validate_manifest(
      raw,
      sample_cols = doc$sample_cols,
      species = doc$species,
      unique_by = doc$unique_by %||% "sample_id",
      allow_duplicates = .yaml_flag(doc$allow_duplicates, "allow_duplicates")
    ),
    corrections = corrections_log(raw)
  )
}

# The dictionary file named by the `dictionary` key, or NULL.
.read_study_dictionary <- function(dictionary, base_dir) {
  if (is.null(dictionary)) {
    return(NULL)
  }
  path <- .study_path(dictionary, base_dir)
  if (!fs::file_exists(path)) {
    cli::cli_abort("Dictionary file not found: {.path {path}}.")
  }
  readr::read_csv(
    path,
    col_types = readr::cols(.default = readr::col_character()),
    na = "",
    show_col_types = FALSE,
    progress = FALSE
  )
}

# Set the QC, derive, and corrections logs from the files named under
# `logs`. The corrections applied while reading follow the saved
# corrections log.
.read_study_logs <- function(cohort, logs, base_dir, applied) {
  logs <- logs %||% list()
  unknown <- setdiff(names(logs), .log_kinds)
  if (length(unknown) > 0) {
    known <- .log_kinds
    cli::cli_abort(
      c(
        "{.field logs} has unknown key{?s}: {.field {unknown}}.",
        "i" = "Known keys: {.field {known}}."
      )
    )
  }
  read_kind <- function(kind) {
    if (is.null(logs[[kind]])) {
      return(.empty_log(kind))
    }
    .read_log(.study_path(logs[[kind]], base_dir), kind)
  }
  S7::set_props(
    cohort,
    qc = read_kind("qc"),
    derived = read_kind("derive"),
    corrections = dplyr::bind_rows(read_kind("corrections"), applied)
  )
}

# The manifest paths from the `manifest` key: one path, or a list of entries
# with a `path` and an optional `assay`. Named by assay, "" when none.
.study_manifest_paths <- function(manifest, base_dir) {
  entries <- if (is.character(manifest)) as.list(manifest) else manifest
  entries <- lapply(entries, function(e) {
    if (is.character(e)) list(path = e) else e
  })
  if (any(vapply(entries, function(e) is.null(e$path), logical(1)))) {
    cli::cli_abort("Each {.field manifest} entry needs a {.field path}.")
  }
  unknown <- setdiff(unlist(lapply(entries, names)), c("path", "assay"))
  if (length(unknown) > 0) {
    cli::cli_abort(
      c(
        "A {.field manifest} entry has unknown key{?s}: {.field {unknown}}.",
        "i" = "An entry takes {.field path} and {.field assay}."
      )
    )
  }
  paths <- vapply(
    entries,
    function(e) as.character(.study_path(e$path, base_dir)),
    character(1)
  )
  names(paths) <- vapply(entries, function(e) e$assay %||% "", character(1))
  paths
}

# Error when a block of the YAML file has a key that `fn` does not take, or
# one named in `skip`, pointing to `extra` for free-form metadata. A study's
# created_at is skipped: it is the time the object was built, and the file
# holds no time for it.
.check_fields <- function(fields, fn, block, skip = character()) {
  unknown <- setdiff(names(fields), setdiff(names(formals(fn)), skip))
  if (length(unknown) > 0) {
    cli::cli_abort(
      c(
        "The {block} block has unknown key{?s}: {.field {unknown}}.",
        "i" = "Put free-form metadata, such as a license, under {.field extra}."
      )
    )
  }
  fields
}

# A key of the YAML file that holds true or false, FALSE when absent.
.yaml_flag <- function(value, key) {
  value <- value %||% FALSE
  if (!checkmate::test_flag(value)) {
    cli::cli_abort(
      "The {.field {key}} key of the study file is not true or false."
    )
  }
  value
}

# A path from the YAML file, with each ${NAME} filled from the environment,
# resolved relative to the file's directory unless it is already absolute.
# A URI such as s3://bucket/x is kept as written.
.study_path <- function(p, base_dir) {
  p <- .expand_env(p)
  if (.is_uri(p)) {
    return(p)
  }
  # path_norm() folds "..", so two studies that point at one shared folder
  # read back the same path. It comes after the URI check, since it would
  # turn s3://bucket into s3:/bucket.
  fs::path_norm(if (fs::is_absolute_path(p)) p else fs::path(base_dir, p))
}

# TRUE for a path with a URI scheme, such as s3:// or https://.
.is_uri <- function(p) {
  grepl("^[A-Za-z][A-Za-z0-9+.-]+://", p)
}

# Replace each ${NAME} in `p` with the value of that environment variable,
# in one pass, so a ${NAME} inside a value is never expanded. A variable
# that is not set, or is empty, is an error: an empty root would turn
# ${ROOT}/tables into /tables.
.expand_env <- function(p) {
  checkmate::assert_string(p, min.chars = 1)
  hits <- gregexpr("\\$\\{[A-Za-z_][A-Za-z0-9_]*\\}", p)
  tokens <- regmatches(p, hits)[[1]]
  if (length(tokens) == 0) {
    return(p)
  }
  names <- substr(tokens, 3, nchar(tokens) - 1)
  values <- Sys.getenv(names, unset = "", names = FALSE)
  if (!all(nzchar(values))) {
    name <- names[!nzchar(values)][[1]]
    cli::cli_abort(
      c(
        "The study file uses {.envvar {name}}, which is not set.",
        "i" = "Path: {.path {p}}.",
        "i" = "Set it, for example in {.file .Renviron}, and read the file again."
      )
    )
  }
  regmatches(p, hits) <- list(values)
  p
}

# One entry of `paths` as written to the study file: under a variable of
# `env` when one matches, else relative or as stored.
.write_path <- function(p, base_dir, relative, env) {
  if (.is_uri(p)) {
    return(as.character(p))
  }
  for (name in env) {
    out <- .under_env(p, name, base_dir)
    if (!is.null(out)) {
      return(out)
    }
  }
  if (relative) {
    return(.relative_to(p, base_dir))
  }
  as.character(p)
}

# `p` as `${name}` or `${name}/rest` when it sits in the folder the variable
# names, else NULL. A relative value counts from `base_dir`, the folder of
# the study file, since read_study_yaml() resolves the filled path there.
.under_env <- function(p, name, base_dir) {
  value <- Sys.getenv(name, unset = "")
  if (!nzchar(value)) {
    cli::cli_abort(
      c(
        "{.arg env} names {.envvar {name}}, which is not set.",
        "i" = "Set it, or read it from a file with {.fn read_dotenv}."
      )
    )
  }
  # Windows paths ignore case, so C:/Lab and c:/lab are one folder.
  fold <- if (.Platform$OS.type == "windows") tolower else identity
  root <- as.character(fs::path_abs(value, start = base_dir))
  p <- as.character(fs::path_abs(p))
  if (identical(fold(p), fold(root))) {
    return(sprintf("${%s}", name))
  }
  if (!fs::path_has_parent(fold(p), fold(root))) {
    return(NULL)
  }
  rest <- sub("^/", "", substr(p, nchar(root) + 1, nchar(p)))
  sprintf("${%s}/%s", name, rest)
}

# `p` relative to `base_dir` when both are on the same drive, else `p` as
# an absolute path. fs::path_rel() has no answer across Windows drives.
.relative_to <- function(p, base_dir) {
  p <- fs::path_abs(p)
  same_root <- identical(
    tolower(fs::path_split(p)[[1]][[1]]),
    tolower(fs::path_split(base_dir)[[1]][[1]])
  )
  if (!same_root) {
    return(as.character(p))
  }
  as.character(fs::path_rel(p, base_dir))
}

# The yaml package writes TRUE and FALSE as yes and no, which YAML 1.2
# tools such as Ajv read as text. Write true and false; .na keeps a missing
# value for R.
.yaml_logical <- function(x) {
  out <- ifelse(x, "true", "false")
  out[is.na(x)] <- ".na"
  class(out) <- "verbatim"
  out
}

.require_yaml <- function() {
  if (!requireNamespace("yaml", quietly = TRUE)) {
    cli::cli_abort(
      c(
        "Reading or writing a study YAML file needs the {.pkg yaml} package.",
        "i" = "Install it with {.code install.packages(\"yaml\")}."
      )
    )
  }
}

#' Write a cohort as a study YAML file
#'
#' The inverse of [read_study_yaml()]: writes the cohort's study metadata,
#' its manifest, its paths, its registered analysis specs, and its logs to a
#' study YAML file, with the manifest and the logs as CSV files.
#'
#' @param cohort A [Cohort] object.
#' @param path Output path for the study YAML file.
#' @param manifest Path for the manifest file, resolved relative to `path`'s
#'   directory unless absolute. Default `"manifest.csv"`.
#' @param relative Logical. When `TRUE`, each entry of `cohort@paths` is
#'   written relative to the folder of the study file, so the study folder
#'   can move to another machine. A path on another drive stays absolute.
#'   When `FALSE` (default), the paths are written as they are stored.
#' @param env Character vector of environment variable names, such as
#'   `"STUDY_DATA"`. An entry of `cohort@paths` that sits in the folder a
#'   variable names is written as `${STUDY_DATA}/...`, which
#'   [read_study_yaml()] fills in again. A variable that is not set is an
#'   error. A relative value counts from the folder of the study file, as
#'   in [read_study_yaml()]. The first variable that matches is used, and
#'   `relative` applies to the paths that match none. Defaults to none.
#'
#' @return `path`, invisibly.
#'
#' @details
#' [read_study_yaml()] resolves a relative path against the folder of the
#' study file. A relative path stored in the cohort is relative to the R
#' working directory, so write it with `relative = TRUE`, or the study file
#' points to the wrong place when the two folders differ. To share a study
#' file between machines whose data sits in different places, name the
#' variable that holds the data folder in `env`. A path read from
#' `${STUDY_ROOT}/tables` is then written back the same way.
#'
#' A cohort has no stored corrections file, so a `corrections:` key is never
#' written; the manifest written out already reflects any correction that
#' was applied before the cohort was built.
#'
#' Each log that has rows is written next to the manifest, as
#' `qc_log.csv`, `derive_log.csv`, and `corrections_log.csv`, and listed
#' under a `logs:` key. A time is written in UTC, such as
#' `2026-09-29T21:19:07Z`, and the cutoffs of a derived column as
#' `young=0|old=40`. A column dictionary with rows is written the same way,
#' as `dictionary.csv` under a `dictionary:` key. Text files keep the record
#' readable in a diff and from other languages. [cohort_save()] keeps the same logs in a binary file.
#'
#' @examplesIf requireNamespace("yaml", quietly = TRUE)
#' data(example_cohort)
#' dir <- tempfile()
#' dir.create(dir)
#' write_study_yaml(example_cohort, file.path(dir, "study.yaml"))
#' cat(readLines(file.path(dir, "study.yaml")), sep = "\n")
#'
#' # Paths inside the study folder are written relative to it.
#' cohort <- cohort_new(
#'   subject_tbl = example_cohort@subject_tbl,
#'   sample_map = example_cohort@sample_map,
#'   paths = list(results = file.path(dir, "results"))
#' )
#' write_study_yaml(cohort, file.path(dir, "study.yaml"), relative = TRUE)
#' grep("results", readLines(file.path(dir, "study.yaml")), value = TRUE)
#'
#' @seealso [read_study_yaml()], [write_manifest()]
#' @export
write_study_yaml <- function(
  cohort,
  path,
  manifest = "manifest.csv",
  relative = FALSE,
  env = character()
) {
  .require_yaml()
  if (!S7::S7_inherits(cohort, Cohort)) {
    cli::cli_abort("`cohort` must be a Cohort object.")
  }
  checkmate::assert_string(path, min.chars = 1)
  checkmate::assert_string(manifest, min.chars = 1)
  checkmate::assert_flag(relative)
  checkmate::assert_character(
    env,
    any.missing = FALSE,
    pattern = "^[A-Za-z_][A-Za-z0-9_]*$"
  )

  base_dir <- fs::path_dir(fs::path_abs(path))
  manifest_path <- .study_path(manifest, base_dir)
  fs::dir_create(fs::path_dir(manifest_path))
  write_manifest(cohort, manifest_path)

  doc <- list(manifest = manifest)
  if (!is.null(cohort@study)) {
    doc$study <- .study_to_list(cohort@study)
  }

  extra_cols <- setdiff(
    names(cohort@sample_map),
    c("subject_id", .manifest_key_cols, .known_sample_cols)
  )
  if (length(extra_cols) > 0) {
    doc$sample_cols <- extra_cols
  }
  if (anyDuplicated(cohort@sample_map[c("assay", "sample_id")]) > 0) {
    doc$allow_duplicates <- TRUE
  } else if (anyDuplicated(cohort@sample_map$sample_id) > 0) {
    doc$unique_by <- c("assay", "sample_id")
  }
  if (length(cohort@paths) > 0) {
    doc$paths <- lapply(
      cohort@paths,
      .write_path,
      base_dir = base_dir,
      relative = relative,
      env = env
    )
  }
  if (length(cohort@contrasts) > 0) {
    doc$contrasts <- unname(lapply(cohort@contrasts, .contrast_to_list))
  }
  if (length(cohort@registry) > 0) {
    doc$analyses <- unname(lapply(cohort@registry, .analysis_spec_to_list))
  }
  if (nrow(cohort@dictionary) > 0) {
    doc$dictionary <- .beside(manifest, "dictionary.csv")
    readr::write_csv(
      cohort@dictionary,
      .study_path(doc$dictionary, base_dir),
      na = ""
    )
  }
  logs <- .write_study_logs(cohort, manifest, base_dir)
  if (length(logs) > 0) {
    doc$logs <- logs
  }

  yaml::write_yaml(doc, path, handlers = list(logical = .yaml_logical))
  invisible(path)
}

# Write each log that has rows next to the manifest. Returns the paths as
# written in the YAML, named by log kind.
.write_study_logs <- function(cohort, manifest, base_dir) {
  logs <- list()
  for (kind in .log_kinds) {
    log <- .cohort_log(cohort, kind)
    if (nrow(log) == 0) {
      next
    }
    rel <- .beside(manifest, sprintf("%s_log.csv", kind))
    .write_log(log, .study_path(rel, base_dir))
    logs[[kind]] <- rel
  }
  logs
}

# `file` in the same folder as the path `next_to`, written without a
# leading "./".
.beside <- function(next_to, file) {
  dir <- fs::path_dir(next_to)
  if (dir == ".") file else as.character(fs::path(dir, file))
}

.study_to_list <- function(study) {
  out <- list(study_id = study@study_id, title = study@title)
  out <- .add_if_set(out, "description", study@description)
  out <- .add_if_set(out, "hypotheses", study@hypotheses)
  out <- .add_if_set(out, "aims", study@aims)
  out <- .add_if_set(out, "assays", study@assays)
  out <- .add_if_set(out, "genome_builds", study@genome_builds)
  out <- .add_if_set(out, "tags", study@tags)
  out <- .add_if_set(out, "extra", study@extra)
  out
}

.analysis_spec_to_list <- function(spec) {
  out <- list(name = spec@name, assay = spec@assay, level = spec@level)
  fields <- c(
    "format",
    "description",
    "path_template",
    "root_key",
    "reader",
    "key_cols",
    "feature_type",
    "gene_col",
    "id_type",
    "role_a",
    "role_b",
    "pair_sep",
    "extra"
  )
  # The roles and the separator only mean something for a pair spec.
  if (spec@level != "pair") {
    fields <- setdiff(fields, c("role_a", "role_b", "pair_sep"))
  }
  for (field in fields) {
    out <- .add_if_set(out, field, S7::prop(spec, field))
  }
  out
}

# Add `field = value` to `out` unless value is empty or a single NA.
.add_if_set <- function(out, field, value) {
  if (length(value) == 0) {
    return(out)
  }
  if (length(value) == 1 && is.character(value) && is.na(value)) {
    return(out)
  }
  out[[field]] <- if (is.list(value)) value else as.vector(value)
  out
}
