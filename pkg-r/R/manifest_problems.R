#' List every problem in a manifest as a table
#'
#' Runs the checks of [validate_manifest()] and returns every problem it
#' finds as one row, where [validate_manifest()] stops at the first kind of
#' problem and shows at most five ids. Use it to fix a large manifest in one
#' pass, or from a program that needs to know which subject, sample, or
#' column is wrong.
#'
#' @inheritParams validate_manifest
#'
#' @return A tibble with one row per problem and the columns:
#'   - `check`: the kind of problem, one of `"missing_column"`,
#'     `"missing_key"`, `"space"`, `"case"`, `"subject_conflict"`, and
#'     `"duplicate_sample"`.
#'   - `row`: the manifest row, for a problem that belongs to one row.
#'   - `subject_id`, `sample_id`: the ids involved, when known.
#'   - `column`: the manifest column involved.
#'   - `detail`: the values involved, in words.
#'
#'   No rows when the manifest passes.
#'
#' @details
#' A missing required column stops the other checks, since they need that
#' column. Rows with a missing `subject_id`, `assay`, or `sample_id` are
#' reported and then left out of the conflict and duplicate checks.
#'
#' @examples
#' manifest <- data.frame(
#'   subject_id = c("R1", "R1", "R2"), species = "human",
#'   sex = c("F", "M", "M"), assay = "wes",
#'   sample_id = c("A1", "A2", "A2")
#' )
#' manifest_problems(manifest)
#'
#' @seealso [validate_manifest()]
#' @export
manifest_problems <- function(
  manifest,
  sample_cols = NULL,
  species = NULL,
  allow_duplicates = FALSE,
  missing_is_conflict = FALSE,
  unique_by = "sample_id"
) {
  if (!is.data.frame(manifest)) {
    cli::cli_abort("`manifest` must be a data.frame or tibble.")
  }
  if (!is.null(sample_cols)) {
    checkmate::assert_character(sample_cols, min.chars = 1, any.missing = FALSE)
  }
  checkmate::assert_flag(allow_duplicates)
  checkmate::assert_flag(missing_is_conflict)
  unique_by <- .check_unique_by(unique_by)

  missing_cols <- setdiff(
    c("subject_id", "assay", "sample_id"),
    names(manifest)
  )
  if (length(missing_cols) > 0) {
    return(.problems(
      "missing_column",
      column = missing_cols,
      detail = "required column is absent"
    ))
  }

  manifest <- .coerce_manifest(manifest, species)
  keyed <- stats::complete.cases(manifest[c(
    "subject_id",
    "assay",
    "sample_id"
  )])
  complete <- manifest[keyed, , drop = FALSE]
  sample_level_cols <- .sample_level_cols(complete, sample_cols)
  subject_wide <- complete[setdiff(names(complete), sample_level_cols)]
  sample_map <- .build_sample_map(complete, sample_level_cols)

  dplyr::bind_rows(
    .problems(character()),
    .missing_key_problems(manifest),
    .spelling_problems(manifest),
    .conflict_problems(subject_wide, missing_is_conflict),
    if (!allow_duplicates) .duplicate_problems(sample_map, unique_by)
  )
}

# Problem rows in the shape manifest_problems() returns.
.problems <- function(
  check,
  row = NA_integer_,
  subject_id = NA_character_,
  sample_id = NA_character_,
  column = NA_character_,
  detail = NA_character_
) {
  tibble::tibble(
    check = check,
    row = row,
    subject_id = subject_id,
    sample_id = sample_id,
    column = column,
    detail = detail
  )
}

.missing_key_problems <- function(manifest) {
  out <- list()
  for (col in c("subject_id", "assay", "sample_id")) {
    rows <- which(is.na(manifest[[col]]))
    if (length(rows) > 0) {
      out[[col]] <- .problems(
        rep("missing_key", length(rows)),
        row = rows,
        subject_id = manifest$subject_id[rows],
        sample_id = manifest$sample_id[rows],
        column = col,
        detail = "value is missing"
      )
    }
  }
  dplyr::bind_rows(out)
}

.spelling_problems <- function(manifest) {
  found <- .id_spelling_problems(manifest)
  label <- c(
    space = "space at the start or the end:",
    case = "differ only by letter case:"
  )
  detail <- paste(unname(label[found$kind]), found$values)
  .problems(found$kind, column = found$column, detail = detail)
}

.conflict_problems <- function(subject_wide, missing_is_conflict) {
  found <- .subject_conflict_rows(subject_wide, na_rm = !missing_is_conflict)
  .problems(
    rep("subject_conflict", nrow(found)),
    subject_id = found$subject_id,
    column = found$column,
    detail = paste("values:", found$values)
  )
}

.duplicate_problems <- function(sample_map, unique_by) {
  found <- .duplicate_samples(sample_map, unique_by)
  where <- ifelse(is.na(found$assay), "", paste(" in assay", found$assay))
  .problems(
    rep("duplicate_sample", nrow(found)),
    subject_id = found$subject_ids,
    sample_id = found$sample_id,
    column = "sample_id",
    detail = sprintf("repeats under %s%s", toString(unique_by), where)
  )
}
