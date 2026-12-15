#' Read and validate a long-format manifest file
#'
#' Reads a manifest from CSV, TSV, or Excel and delegates to
#' [validate_manifest()] for validation and structuring. Every column is
#' read as character, so an id like `"007"` or `"1.10"` is never silently
#' turned into a number. Several files, such as one sample sheet per assay,
#' are stacked into one manifest first.
#'
#' @param path Character vector of file paths, one or more. The format of
#'   each file is chosen from its extension (`.csv`, `.tsv`/`.tab`,
#'   `.xlsx`/`.xls`), or by counting commas and tabs in the first line for
#'   any other extension. A name on an element, as in
#'   `c(bulk_rna = "rna_samples.csv")`, fills the `assay` column of a file
#'   that has none.
#' @param ... Additional named arguments passed to the underlying reader:
#'   [readr::read_delim()] for a delimited text file, or
#'   [readxl::read_excel()] for an Excel file.
#' @param delim Optional character scalar overriding delimiter detection for
#'   a delimited text file. Ignored for Excel files. Applies to every file.
#' @param sheet Optional sheet name or number, passed to
#'   [readxl::read_excel()]. Ignored for a delimited text file. Applies to
#'   every file.
#' @param sample_cols,species,allow_duplicates,missing_is_conflict,unique_by
#'   Passed to
#'   [validate_manifest()].
#'
#' @return The list returned by [validate_manifest()]: `subject_tbl`,
#'   `sample_map`, and `completeness_tbl`.
#'
#' @details
#' The file must be in long format with one row per sample. See
#' [validate_manifest()] for the required columns and the full validation
#' rules. Reading an Excel file needs the \pkg{readxl} package.
#'
#' Several files are stacked by column name, so a column that one file does
#' not have is `NA` for the rows of that file. The subject-level columns are
#' then checked across all files. A missing value is no conflict (see
#' `missing_is_conflict`). Two different values for one subject are an
#' error that names the subject, the column, and the file each value came
#' from.
#'
#' @examples
#' manifest_file <- tempfile(fileext = ".csv")
#' writeLines(
#'   c(
#'     "subject_id,species,assay,sample_id,role",
#'     "RAT001,rat,wes,WES_T1,tumor",
#'     "RAT001,rat,wes,WES_N1,normal",
#'     "MOUSE1,mouse,atac,ATAC_1,NA"
#'   ),
#'   manifest_file
#' )
#'
#' parsed <- read_manifest(manifest_file)
#' parsed$subject_tbl
#' parsed$sample_map
#'
#' # One sheet per assay, with no assay column in either.
#' rna_file <- tempfile(fileext = ".csv")
#' writeLines(c("subject_id,species,sample_id", "P1,human,R1"), rna_file)
#' protein_file <- tempfile(fileext = ".csv")
#' writeLines(c("subject_id,sex,sample_id", "P1,F,PR1"), protein_file)
#'
#' parsed <- read_manifest(c(bulk_rna = rna_file, proteomics = protein_file))
#' parsed$subject_tbl
#' parsed$sample_map
#'
#' @seealso [validate_manifest()] for the validation rules,
#'   [manifest_from_wide()] for reshaping a wide table first,
#'   [cohort_new()] for creating a Cohort from manifest data
#' @export
read_manifest <- function(
  path,
  ...,
  delim = NULL,
  sheet = NULL,
  sample_cols = NULL,
  species = NULL,
  allow_duplicates = FALSE,
  missing_is_conflict = FALSE,
  unique_by = "sample_id"
) {
  manifest <- .read_manifest_files(path, delim = delim, sheet = sheet, ...)
  if (length(path) > 1) {
    .check_file_conflicts(manifest, sample_cols, species)
    manifest$.manifest_file <- NULL
  }

  validate_manifest(
    manifest,
    sample_cols = sample_cols,
    species = species,
    allow_duplicates = allow_duplicates,
    missing_is_conflict = missing_is_conflict,
    unique_by = unique_by
  )
}

# Read one or more manifest files. A name on a path fills the assay column
# of a file that has none. More than one file is stacked by column name,
# with the path of each row in a .manifest_file column, which the caller
# drops after .check_file_conflicts().
.read_manifest_files <- function(path, delim = NULL, sheet = NULL, ...) {
  checkmate::assert_character(
    path,
    min.len = 1,
    min.chars = 1,
    any.missing = FALSE
  )
  missing <- path[!fs::file_exists(path)]
  if (length(missing) > 0) {
    cli::cli_abort("Manifest file{?s} not found: {.path {missing}}.")
  }

  assays <- names(path) %||% rep("", length(path))
  tables <- lapply(seq_along(path), function(i) {
    tbl <- .read_manifest_file(path[[i]], delim = delim, sheet = sheet, ...)
    if (nzchar(assays[[i]]) && !"assay" %in% names(tbl)) {
      tbl$assay <- assays[[i]]
    }
    tbl
  })
  if (length(tables) == 1) {
    return(tables[[1]])
  }
  names(tables) <- unname(path)
  dplyr::bind_rows(tables, .id = ".manifest_file")
}

# Error when the files of a stacked manifest give different values of a
# subject-level column for one subject, naming each value and its file, for
# example "R1 (sex: F in rna.csv, M in prot.csv)". validate_manifest() would
# name only the subject and the column.
.check_file_conflicts <- function(stacked, sample_cols, species) {
  manifest <- .coerce_manifest(stacked, species)
  subject_cols <- setdiff(
    names(manifest),
    c(.sample_level_cols(manifest, sample_cols), "subject_id", ".manifest_file")
  )
  labels <- .file_labels(unique(manifest$.manifest_file))
  msgs <- character()
  for (col in subject_cols) {
    given <- manifest[!is.na(manifest[[col]]), , drop = FALSE]
    values <- unique(given[c("subject_id", col, ".manifest_file")])
    per_subject <- table(unique(values[c("subject_id", col)])$subject_id)
    for (id in names(per_subject)[per_subject > 1]) {
      rows <- values[values$subject_id == id, , drop = FALSE]
      where <- paste(rows[[col]], "in", labels[rows$.manifest_file])
      msgs <- c(msgs, sprintf("%s (%s: %s)", id, col, toString(where)))
    }
  }
  if (length(msgs) > 0) {
    msgs <- toString(.head_ids_verbatim(msgs))
    cli::cli_abort(
      c(
        "The manifest files disagree on subject-level metadata.",
        "i" = "Subject, column, and values: {msgs}.",
        "i" = "If a column varies per sample, pass it in `sample_cols`."
      )
    )
  }
  invisible(stacked)
}

# A short label per path for messages: the file name, or the whole path when
# two paths share a file name, such as rna/samples.csv and prot/samples.csv.
.file_labels <- function(paths) {
  names <- fs::path_file(paths)
  shared <- names %in% names[duplicated(names)]
  names[shared] <- paths[shared]
  stats::setNames(names, paths)
}

# The file-reading half of read_manifest(), without the validation step.
# Used directly by read_study_yaml(), which validates only after optionally
# applying corrections to the raw table.
.read_manifest_file <- function(path, delim = NULL, sheet = NULL, ...) {
  ext <- tolower(fs::path_ext(path))
  manifest <- if (ext %in% c("xlsx", "xls")) {
    .read_manifest_excel(path, sheet, ...)
  } else {
    .read_manifest_delim(path, delim %||% .manifest_delim(path, ext), ...)
  }
  tibble::as_tibble(manifest)
}

# Fill in a default for each name in `defaults` that `dots` does not already
# set, so a caller can override col_types or na through `...` if needed.
.with_defaults <- function(dots, defaults) {
  for (nm in names(defaults)) {
    if (is.null(dots[[nm]])) {
      dots[[nm]] <- defaults[[nm]]
    }
  }
  dots
}

.read_manifest_delim <- function(path, delim, ...) {
  dots <- .with_defaults(
    list(...),
    list(
      col_types = readr::cols(.default = readr::col_character()),
      na = c("", "NA")
    )
  )
  do.call(
    readr::read_delim,
    c(list(file = path, delim = delim, show_col_types = FALSE), dots)
  )
}

.read_manifest_excel <- function(path, sheet, ...) {
  if (!requireNamespace("readxl", quietly = TRUE)) {
    cli::cli_abort(
      c(
        "Reading an Excel manifest needs the {.pkg readxl} package.",
        "i" = "Install it with {.code install.packages(\"readxl\")}."
      )
    )
  }
  dots <- .with_defaults(list(...), list(col_types = "text"))
  do.call(readxl::read_excel, c(list(path = path, sheet = sheet), dots))
}

# csv -> comma, tsv/tab -> tab, anything else -> sniffed from the first line.
.manifest_delim <- function(path, ext) {
  switch(
    ext,
    csv = ",",
    tsv = ,
    tab = "\t",
    .sniff_delim(path)
  )
}

# More tabs than commas in the first line means tab-delimited; otherwise
# comma. An empty file defaults to comma.
.sniff_delim <- function(path) {
  first_line <- readLines(path, n = 1, warn = FALSE)
  if (length(first_line) == 0) {
    return(",")
  }
  n_tab <- lengths(regmatches(
    first_line,
    gregexpr("\t", first_line, fixed = TRUE)
  ))
  n_comma <- lengths(regmatches(
    first_line,
    gregexpr(",", first_line, fixed = TRUE)
  ))
  if (n_tab > n_comma) "\t" else ","
}

#' Reshape a wide sample table into a long-format manifest
#'
#' Many sample sheets start wide: one row per subject, with one column per
#' assay-and-role combination (e.g. `wes_tumor_id`, `wes_normal_id`,
#' `scrna_id`). This turns such a table into the long format
#' [validate_manifest()] expects, one row per non-missing sample id.
#'
#' @param x A data.frame or tibble, one row per subject.
#' @param id_cols A data.frame or tibble describing the columns of `x` that
#'   hold sample ids, with columns:
#'   - `column`: name of a column in `x`.
#'   - `assay`: the assay that column's ids belong to.
#'   - `role`: optional; the role of that column's samples. Defaults to `NA`
#'     for every row when absent.
#' @param subject_id Character scalar naming the subject id column in `x`.
#'   Default `"subject_id"`.
#'
#' @return A long-format tibble: one row per non-missing sample id in any
#'   `id_cols$column`, with `subject_id`, `assay`, `sample_id`, `role`, and
#'   every column of `x` that is not in `id_cols$column`. Pass it to
#'   [validate_manifest()] next.
#'
#' @details
#' A blank or `NA` value in an id column contributes no row, so a subject
#' missing one assay is not stamped with an empty sample id.
#'
#' @examples
#' wide <- data.frame(
#'   subject_id = c("R1", "R2"),
#'   species = "rat",
#'   wes_tumor_id = c("WES_T1", "WES_T2"),
#'   wes_normal_id = c("WES_N1", NA),
#'   scrna_id = c("SC_1", "SC_2")
#' )
#' id_cols <- data.frame(
#'   column = c("wes_tumor_id", "wes_normal_id", "scrna_id"),
#'   assay = c("wes", "wes", "scrna"),
#'   role = c("tumor", "normal", NA)
#' )
#'
#' long <- manifest_from_wide(wide, id_cols)
#' long
#' validate_manifest(long)
#'
#' @seealso [read_manifest()], [validate_manifest()]
#' @export
manifest_from_wide <- function(x, id_cols, subject_id = "subject_id") {
  checkmate::assert_data_frame(x)
  checkmate::assert_string(subject_id, min.chars = 1)
  if (!subject_id %in% names(x)) {
    cli::cli_abort(
      "`x` must have a {.field {subject_id}} column, as named by `subject_id`."
    )
  }
  id_cols <- .check_id_cols(id_cols, names(x))

  keep_cols <- setdiff(names(x), id_cols$column)
  long <- dplyr::bind_rows(lapply(seq_len(nrow(id_cols)), function(i) {
    row <- x[keep_cols]
    row$assay <- id_cols$assay[[i]]
    row$sample_id <- .as_chr_na(x[[id_cols$column[[i]]]])
    row$role <- id_cols$role[[i]]
    row
  }))

  long <- long[!is.na(long$sample_id), , drop = FALSE]
  if (!identical(subject_id, "subject_id")) {
    names(long)[names(long) == subject_id] <- "subject_id"
  }
  tibble::as_tibble(long)
}

.id_cols_required <- c("column", "assay")

# Checks id_cols has the required columns, fills a missing role with NA,
# coerces to character, and checks every named column exists in x.
.check_id_cols <- function(id_cols, available_cols) {
  checkmate::assert_data_frame(id_cols)
  missing <- setdiff(.id_cols_required, names(id_cols))
  if (length(missing) > 0) {
    cli::cli_abort(
      c(
        "`id_cols` is missing required column{?s}: {.field {missing}}.",
        "i" = "It needs {.field column} and {.field assay}, and optionally {.field role}."
      )
    )
  }

  id_cols <- tibble::as_tibble(id_cols)
  id_cols$column <- as.character(id_cols$column)
  id_cols$assay <- as.character(id_cols$assay)
  id_cols$role <- if ("role" %in% names(id_cols)) {
    as.character(id_cols$role)
  } else {
    NA_character_
  }

  unknown <- setdiff(id_cols$column, available_cols)
  if (length(unknown) > 0) {
    cli::cli_abort(
      c(
        "`id_cols$column` names columns not found in `x`: {.field {unknown}}."
      )
    )
  }
  id_cols
}

#' Write a manifest or a cohort's tables to a delimited file
#'
#' Joins a cohort's (or a [validate_manifest()] result's) `sample_map` and
#' `subject_tbl` back into one long-format manifest and writes it to a CSV,
#' TSV, or other delimited file.
#'
#' @param x A [Cohort] object, or the list returned by [validate_manifest()]
#'   or [read_manifest()] (anything with `subject_tbl` and `sample_map`).
#' @param path Output file path. The delimiter is chosen from the extension
#'   unless `delim` is given.
#' @param delim Optional character scalar overriding delimiter detection.
#'
#' @return The written manifest tibble, invisibly.
#'
#' @details
#' Columns are ordered `subject_id`, then the other subject-level columns,
#' then the sample-level columns (`assay`, `sample_id`, `role`, and any
#' extra ones). A missing value is written as an empty field. A column other
#' than `subject_id` that is in both tables is an error, since one flat
#' manifest cannot hold two columns of the same name.
#'
#' @examples
#' manifest <- data.frame(
#'   subject_id = "R1",
#'   species = "rat",
#'   assay = "wes",
#'   sample_id = "T1",
#'   role = "tumor",
#'   stringsAsFactors = FALSE
#' )
#' parsed <- validate_manifest(manifest)
#'
#' out <- tempfile(fileext = ".csv")
#' write_manifest(parsed, out)
#' readLines(out)
#'
#' @seealso [read_manifest()], [validate_manifest()], [cohort_save()]
#' @export
write_manifest <- function(x, path, delim = NULL) {
  checkmate::assert_string(path, min.chars = 1)
  tbls <- .manifest_tables(x)
  .check_shared_cols(tbls$subject_tbl, tbls$sample_map)

  manifest <- dplyr::left_join(
    tbls$sample_map,
    tbls$subject_tbl,
    by = "subject_id"
  )
  subject_cols <- setdiff(names(tbls$subject_tbl), "subject_id")
  manifest <- dplyr::relocate(
    manifest,
    "subject_id",
    dplyr::all_of(subject_cols)
  )

  delim <- delim %||% .manifest_delim(path, tolower(fs::path_ext(path)))
  readr::write_delim(manifest, path, delim = delim, na = "")
  invisible(manifest)
}

# Read subject_tbl/sample_map off a Cohort or a validate_manifest()-shaped
# list, so write_manifest() accepts either.
.manifest_tables <- function(x) {
  if (S7::S7_inherits(x, Cohort)) {
    return(list(subject_tbl = x@subject_tbl, sample_map = x@sample_map))
  }
  if (is.list(x) && all(c("subject_tbl", "sample_map") %in% names(x))) {
    return(list(subject_tbl = x$subject_tbl, sample_map = x$sample_map))
  }
  cli::cli_abort(
    "`x` must be a Cohort object or a list with `subject_tbl` and `sample_map`."
  )
}

#' Save a cohort to an RDS file
#'
#' Wraps a [Cohort] with a small format marker and the package version, and
#' writes it with [saveRDS()]. Read it back with [cohort_read()].
#'
#' @param cohort A [Cohort] object.
#' @param path Output file path, conventionally ending in `.rds`.
#'
#' @return `path`, invisibly.
#'
#' @details
#' A lazy table from `load_analysis(lazy = TRUE)` holds a handle to files on
#' disk, not the rows, so it does not survive a save. Load it again after
#' [cohort_read()].
#'
#' @examples
#' data(example_cohort)
#' path <- tempfile(fileext = ".rds")
#' cohort_save(example_cohort, path)
#' cohort_read(path)
#' unlink(path)
#'
#' @seealso [cohort_read()], [write_manifest()]
#' @export
cohort_save <- function(cohort, path) {
  if (!S7::S7_inherits(cohort, Cohort)) {
    cli::cli_abort("`cohort` must be a Cohort object.")
  }
  checkmate::assert_string(path, min.chars = 1)

  wrapper <- list(
    format = 1L,
    biocohort_version = as.character(utils::packageVersion("biocohort")),
    cohort = cohort
  )
  saveRDS(wrapper, path)
  invisible(path)
}

#' Read a cohort saved with cohort_save()
#'
#' Reads the RDS file, checks it is a cohort file, and re-validates the
#' cohort before returning it. A cohort saved by an older version of the
#' package gets the default for each property added since then, and a
#' subject QC flag saved by biocohort 0.1.x as `qc_status`/`qc_reason` in
#' `subject_tbl` is renamed to `subject_qc_status`/`subject_qc_reason`, the
#' names [cohort_qc()] now uses.
#'
#' @param path Path to a file written by [cohort_save()].
#'
#' @return The [Cohort] object.
#'
#' @examples
#' data(example_cohort)
#' path <- tempfile(fileext = ".rds")
#' cohort_save(example_cohort, path)
#'
#' restored <- cohort_read(path)
#' identical(subjects(restored), subjects(example_cohort))
#' unlink(path)
#'
#' @seealso [cohort_save()]
#' @export
cohort_read <- function(path) {
  checkmate::assert_string(path, min.chars = 1)
  if (!fs::file_exists(path)) {
    cli::cli_abort("Cohort file not found: {.path {path}}.")
  }

  wrapper <- readRDS(path)
  if (!is.list(wrapper) || is.null(wrapper$format) || is.null(wrapper$cohort)) {
    cli::cli_abort(
      c(
        "{.path {path}} is not a cohort file.",
        "i" = "Expected a file written by {.fun cohort_save}."
      )
    )
  }
  if (!S7::S7_inherits(wrapper$cohort, Cohort)) {
    cli::cli_abort("{.path {path}} does not contain a Cohort object.")
  }

  cohort <- .rename_old_qc_cols(.fill_missing_props(wrapper$cohort))
  cohort <- .upgrade_registry(cohort)
  validate_cohort(cohort)
  cohort
}

# A cohort saved by an older version lacks the properties added since then.
# Give each one its default, so the object works with this version.
.fill_missing_props <- function(cohort) {
  defaults <- Cohort()
  for (nm in names(S7::props(defaults))) {
    if (is.null(attr(cohort, nm, exact = TRUE))) {
      attr(cohort, nm) <- S7::prop(defaults, nm)
    }
  }
  cohort
}

# Specs saved by biocohort 0.1.x name the pair roles tumor_role and
# normal_role. Move them to role_a and role_b, the names used now. Specs and
# the study also get `extra`, added since.
.upgrade_registry <- function(cohort) {
  if (!is.null(cohort@study) && is.null(attr(cohort@study, "extra"))) {
    study <- cohort@study
    attr(study, "extra") <- list()
    attr(cohort, "study") <- study
  }
  registry <- lapply(cohort@registry, function(spec) {
    if (is.null(attr(spec, "extra", exact = TRUE))) {
      attr(spec, "extra") <- list()
    }
    if (is.null(attr(spec, "role_a", exact = TRUE))) {
      attr(spec, "role_a") <- attr(spec, "tumor_role", exact = TRUE) %||%
        "tumor"
      attr(spec, "role_b") <- attr(spec, "normal_role", exact = TRUE) %||%
        "normal"
      attr(spec, "tumor_role") <- NULL
      attr(spec, "normal_role") <- NULL
    }
    spec
  })
  attr(cohort, "registry") <- registry
  cohort
}

# biocohort 0.1.x wrote a subject flag to subject_tbl as qc_status and
# qc_reason, the names the sample scope uses. Rename them to the subject
# names, so the flags keep working and do not clash with sample flags.
.rename_old_qc_cols <- function(cohort) {
  tbl <- cohort@subject_tbl
  old <- c("qc_status", "qc_reason")
  new <- c("subject_qc_status", "subject_qc_reason")
  if (!any(old %in% names(tbl)) || any(new %in% names(tbl))) {
    return(cohort)
  }
  hit <- names(tbl) %in% old
  names(tbl)[hit] <- new[match(names(tbl)[hit], old)]
  S7::set_props(cohort, subject_tbl = tbl)
}

#' Read and validate a long-format manifest CSV file
#'
#' Reads a tidy, long-format manifest CSV (one row per sample) and delegates to
#' [validate_manifest()] for validation and structuring.
#'
#' @param path Character scalar with file path to a CSV manifest file.
#'   Path must exist and the file must be readable.
#' @param ... Additional named arguments passed to [readr::read_csv()],
#'   such as `col_types`, `skip`, `comment`, etc.
#' @param allow_duplicates Logical. If `TRUE`, a repeated `sample_id` is
#'   permitted. If `FALSE` (default), it raises an error. Passed through to
#'   [validate_manifest()].
#'
#' @return The list returned by [validate_manifest()]: `subject_tbl`,
#'   `sample_map`, and `completeness_tbl`.
#'
#' @details
#' Superseded by [read_manifest()], which also reads TSV and Excel files.
#' This function stays for existing code; new code should call
#' [read_manifest()] instead. Every column is read as character unless `...`
#' supplies its own `col_types`.
#'
#' @examples
#' # Create a temporary long-format CSV manifest
#' manifest_file <- tempfile(fileext = ".csv")
#' writeLines(
#'   c(
#'     "subject_id,species,assay,sample_id,role",
#'     "RAT001,rat,wes,WES_T1,tumor",
#'     "RAT001,rat,wes,WES_N1,normal",
#'     "RAT001,rat,scrna,RNA_1,tumor",
#'     "MOUSE1,mouse,atac,ATAC_1,NA",
#'     "HUM01,human,wgs,WGS_T1,tumor"
#'   ),
#'   manifest_file
#' )
#'
#' # Read and validate the manifest
#' parsed <- read_manifest_csv(manifest_file)
#' parsed$subject_tbl
#' parsed$sample_map
#' parsed$completeness_tbl
#'
#' @seealso [read_manifest()] for CSV, TSV, and Excel in one function,
#'   [validate_manifest()] for the validation rules,
#'   [cohort_new()] for creating a Cohort from manifest data
#' @export
read_manifest_csv <- function(path, ..., allow_duplicates = FALSE) {
  checkmate::assert_string(path, min.chars = 1)
  if (!fs::file_exists(path)) {
    cli::cli_abort("Manifest file not found: {.path {path}}.")
  }

  dots <- .with_defaults(
    list(...),
    list(col_types = readr::cols(.default = readr::col_character()))
  )
  manifest <- do.call(
    readr::read_csv,
    c(list(file = path, show_col_types = FALSE), dots)
  )
  validate_manifest(
    tibble::as_tibble(manifest),
    allow_duplicates = allow_duplicates
  )
}
