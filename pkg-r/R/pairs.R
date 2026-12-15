#' @importFrom rlang .data .env
NULL

#' Derive sample pairs from a sample map
#'
#' Builds paired sample combinations from a canonical long-format
#' `sample_map`: tumor and normal, case and control, day 1 and baseline, or
#' any two roles. Pairing is assay-agnostic. Within each `subject_id` x
#' `assay`, every sample with `role_a` is paired with every sample carrying
#' `role_b`.
#'
#' @param sample_map A long-format sample map (e.g. from [validate_manifest()]),
#'   with columns `subject_id`, `assay`, `sample_id`, and `role`. A Cohort's
#'   `sample_map` (i.e. `cohort@sample_map`) can be passed directly.
#' @param assays Optional character vector of assays to restrict pairing to.
#'   `NULL` (default) pairs within every assay present in `sample_map`.
#' @param role_a Character scalar naming the role on the first side of a
#'   pair, such as the tumor, the case, or the later time point. Default
#'   `"tumor"`.
#' @param role_b Character scalar naming the role on the second side of a
#'   pair, such as the normal, the control, or the baseline. Default
#'   `"normal"`.
#' @param sep Character scalar placed between the two sample ids in `pair_id`.
#'   Default `"__"`. Use the separator your pipeline puts in its file names.
#' @param tumor_role,normal_role Deprecated names of `role_a` and `role_b`.
#'   They still work in this release, with a warning.
#'
#' @return A tibble with one row per derived pair and columns:
#'   - `subject_id`: subject the pair belongs to.
#'   - `assay`: assay the pair was derived within.
#'   - `sample_id_a`: sample id of the `role_a` member.
#'   - `sample_id_b`: sample id of the `role_b` member.
#'   - `pair_id`: composite id, `paste0(sample_id_a, sep, sample_id_b)`.
#'   - `tumor_sample_id`, `normal_sample_id`: the same ids under their old
#'     names. Deprecated; they will be removed in the next release.
#'
#' Subjects lacking either role within an assay contribute no rows. When a
#' subject has more than one sample of `role_a` or `role_b` in an assay,
#' every `role_a` x `role_b` combination is returned.
#'
#' @examples
#' manifest <- data.frame(
#'   subject_id = c("S1", "S1", "S1", "S2"),
#'   species = c("rat", "rat", "rat", "rat"),
#'   assay = c("wes", "wes", "scrna", "wes"),
#'   sample_id = c("T1", "N1", "R1", "N2"),
#'   role = c("tumor", "normal", "tumor", "normal"),
#'   stringsAsFactors = FALSE
#' )
#' parsed <- validate_manifest(manifest)
#'
#' # S1 has a WES tumor/normal pair; S2 has only a normal, so it is dropped.
#' sample_pairs(parsed$sample_map)
#'
#' # Restrict to specific assays
#' sample_pairs(parsed$sample_map, assays = "wes")
#'
#' # Match a pipeline that names files tumor_vs_normal
#' sample_pairs(parsed$sample_map, sep = "_vs_")
#'
#' # The two roles named explicitly, here tumor against normal
#' sample_pairs(parsed$sample_map, role_a = "tumor", role_b = "normal")
#'
#' @seealso [validate_manifest()] for producing a `sample_map`
#' @export
sample_pairs <- function(
  sample_map,
  assays = NULL,
  role_a = "tumor",
  role_b = "normal",
  sep = "__",
  tumor_role = NULL,
  normal_role = NULL
) {
  role_a <- .renamed_arg(
    tumor_role,
    role_a,
    "tumor_role",
    "role_a",
    !missing(role_a)
  )
  role_b <- .renamed_arg(
    normal_role,
    role_b,
    "normal_role",
    "role_b",
    !missing(role_b)
  )
  if (!is.data.frame(sample_map)) {
    cli::cli_abort("`sample_map` must be a data.frame or tibble.")
  }

  required_cols <- c("subject_id", "assay", "sample_id", "role")
  missing_cols <- setdiff(required_cols, names(sample_map))
  if (length(missing_cols) > 0) {
    cli::cli_abort(
      c(
        "`sample_map` is missing required columns.",
        "i" = "Missing: {.field {missing_cols}}."
      )
    )
  }

  checkmate::assert_string(role_a, min.chars = 1)
  checkmate::assert_string(role_b, min.chars = 1)
  checkmate::assert_string(sep, min.chars = 1)
  if (!is.null(assays)) {
    checkmate::assert_character(assays, min.len = 1, any.missing = FALSE)
  }

  sm <- tibble::as_tibble(sample_map)
  if (!is.null(assays)) {
    sm <- dplyr::filter(sm, .data$assay %in% .env$assays)
  }

  side_a <- sm |>
    dplyr::filter(.data$role == .env$role_a) |>
    dplyr::transmute(
      subject_id = .data$subject_id,
      assay = .data$assay,
      sample_id_a = .data$sample_id
    )

  side_b <- sm |>
    dplyr::filter(.data$role == .env$role_b) |>
    dplyr::transmute(
      subject_id = .data$subject_id,
      assay = .data$assay,
      sample_id_b = .data$sample_id
    )

  pairs <- dplyr::inner_join(
    side_a,
    side_b,
    by = c("subject_id", "assay"),
    relationship = "many-to-many"
  )

  dplyr::mutate(
    pairs,
    pair_id = paste0(.data$sample_id_a, .env$sep, .data$sample_id_b),
    tumor_sample_id = .data$sample_id_a,
    normal_sample_id = .data$sample_id_b
  )
}

# The value of a renamed argument: the old one, with a warning, when the
# caller used it, else the new one.
.renamed_arg <- function(old_value, new_value, old, new, new_given) {
  if (is.null(old_value)) {
    return(new_value)
  }
  if (new_given) {
    cli::cli_abort(
      c(
        "Both {.arg {old}} and {.arg {new}} are given.",
        "i" = "{.arg {old}} is the old name of {.arg {new}}. Give {.arg {new}} only."
      )
    )
  }
  cli::cli_warn(
    c(
      "{.arg {old}} is deprecated; use {.arg {new}}.",
      "i" = "{.arg {old}} will be removed in the next release."
    )
  )
  old_value
}
