#' S7 Contrast class
#'
#' A comparison a study chose to make: two groups of one column, with a name
#' and a direction. A cohort keeps its contrasts in a registry, and an
#' [AnalysisSpec] with `level = "contrast"` loads one result file per
#' registered contrast.
#'
#' @param id Character scalar naming the contrast, unique in a cohort. Used
#'   as the `{contrast_id}` path token, so keep it safe for a file name.
#' @param label Character scalar with a readable name. Optional.
#' @param level `"subject"` or `"sample"`: whether `by` is a column of
#'   `subject_tbl` or of `sample_map`.
#' @param by Character scalar naming the column that holds the groups.
#' @param group_a Character scalar, the group on the first side, such as the
#'   cases. Results read as `group_a` against `group_b`.
#' @param group_b Character scalar, the group on the second side, such as
#'   the controls.
#'
#' @return A `Contrast` object.
#'
#' @details
#' Use [contrast_new()] to build one, and [contrast_register()] to add it to
#' a cohort.
#'
#' @examples
#' Contrast(
#'   id = "ko_vs_wt", level = "subject", by = "genotype",
#'   group_a = "KO", group_b = "WT"
#' )
#'
#' @seealso [contrast_new()], [contrast_register()], [contrast_list()]
#' @export
Contrast <- S7::new_class(
  "Contrast",
  properties = list(
    id = S7::new_property(S7::class_character),
    label = S7::new_property(S7::class_character, default = NA_character_),
    level = S7::new_property(S7::class_character, default = "subject"),
    by = S7::new_property(S7::class_character),
    group_a = S7::new_property(S7::class_character),
    group_b = S7::new_property(S7::class_character)
  ),
  validator = function(self) {
    problems <- c(
      .check_scalar_field(self@id, "id"),
      .check_enum(self@level, c("subject", "sample"), "level", na_ok = FALSE),
      .check_scalar_field(self@by, "by"),
      .check_scalar_field(self@group_a, "group_a"),
      .check_scalar_field(self@group_b, "group_b")
    )
    if (length(problems) == 0 && identical(self@group_a, self@group_b)) {
      problems <- "@group_a and @group_b must differ."
    }
    if (length(problems) == 0) NULL else problems
  }
)

#' Create a Contrast object
#'
#' Builds one declared comparison between two groups of a subject or sample
#' column.
#'
#' @inheritParams Contrast
#'
#' @return A [Contrast] object.
#'
#' @examples
#' contrast_new(
#'   id = "case_vs_control", label = "Case against control",
#'   by = "group", group_a = "case", group_b = "control"
#' )
#'
#' @seealso [contrast_register()], [contrast_list()], [cohort_contrasts()]
#' @export
contrast_new <- function(
  id,
  group_a,
  group_b,
  by,
  level = "subject",
  label = NA_character_
) {
  checkmate::assert_string(id, min.chars = 1)
  checkmate::assert_string(group_a, min.chars = 1)
  checkmate::assert_string(group_b, min.chars = 1)
  checkmate::assert_string(by, min.chars = 1)
  checkmate::assert_choice(level, c("subject", "sample"))
  checkmate::assert_string(label, na.ok = TRUE)
  Contrast(
    id = id,
    label = label,
    level = level,
    by = by,
    group_a = group_a,
    group_b = group_b
  )
}

#' Register a contrast in a cohort
#'
#' Adds a [Contrast] to the cohort's registry, after checking that its
#' column exists and holds both groups. A contrast with the same `id` is
#' replaced.
#'
#' @param cohort A [Cohort] object.
#' @param contrast A [Contrast] object.
#'
#' @return A new [Cohort].
#'
#' @examples
#' data(example_cohort)
#' cohort <- contrast_register(
#'   example_cohort,
#'   contrast_new(
#'     id = "ko_vs_wt", by = "genotype", group_a = "KO", group_b = "WT"
#'   )
#' )
#' contrast_list(cohort)
#'
#' @seealso [contrast_new()], [contrast_list()]
#' @export
contrast_register <- function(cohort, contrast) {
  if (!S7::S7_inherits(cohort, Cohort)) {
    cli::cli_abort("`cohort` must be a Cohort object.")
  }
  if (!S7::S7_inherits(contrast, Contrast)) {
    cli::cli_abort("`contrast` must be a Contrast object.")
  }
  .add_contrast(cohort, contrast)
}

# Store a contrast after checking its column and its groups. The study
# reader passes missing_group = "warn": a filter can empty a group before
# the file is written, and the file still declares the contrast.
.add_contrast <- function(cohort, contrast, missing_group = "error") {
  .check_contrast_groups(cohort, contrast, missing_group)
  contrasts <- cohort@contrasts
  contrasts[[contrast@id]] <- contrast
  S7::set_props(cohort, contrasts = contrasts)
}

# Error unless the column of a contrast exists at its level and holds both
# groups. With missing_group = "warn", a group with no rows is a warning.
.check_contrast_groups <- function(cohort, contrast, missing_group = "error") {
  tbl <- .contrast_table(cohort, contrast)
  if (!contrast@by %in% names(tbl)) {
    cli::cli_abort(
      c(
        "Contrast {.val {contrast@id}} uses column {.field {contrast@by}}.",
        "x" = "It is not a {contrast@level}-level column.",
        "i" = "Set {.field level} to where the column is."
      )
    )
  }
  missing <- setdiff(c(contrast@group_a, contrast@group_b), tbl[[contrast@by]])
  if (length(missing) == 0) {
    return(invisible(contrast))
  }
  msg <- c(
    "Contrast {.val {contrast@id}} names group{?s} not in the data.",
    "i" = "Not found in {.field {contrast@by}}: {.val {missing}}."
  )
  if (identical(missing_group, "warn")) {
    cli::cli_warn(c(
      msg,
      "i" = "The contrast is kept, with no rows in that group."
    ))
    return(invisible(contrast))
  }
  cli::cli_abort(msg)
}

.contrast_table <- function(cohort, contrast) {
  if (contrast@level == "subject") cohort@subject_tbl else cohort@sample_map
}

#' List the contrasts registered in a cohort
#'
#' @param cohort A [Cohort] object.
#'
#' @return A tibble with one row per contrast: `id`, `label`, `level`, `by`,
#'   `group_a`, `group_b`, and `n_a` and `n_b`, the number of subjects or
#'   samples in each group now. No rows when none is registered.
#'
#' @examples
#' data(example_cohort)
#' contrast_list(example_cohort)
#'
#' @seealso [contrast_register()]
#' @export
contrast_list <- function(cohort) {
  if (!S7::S7_inherits(cohort, Cohort)) {
    cli::cli_abort("`cohort` must be a Cohort object.")
  }
  rows <- lapply(cohort@contrasts, function(x) {
    values <- .contrast_table(cohort, x)[[x@by]]
    tibble::tibble(
      id = x@id,
      label = x@label,
      level = x@level,
      by = x@by,
      group_a = x@group_a,
      group_b = x@group_b,
      n_a = sum(values %in% x@group_a),
      n_b = sum(values %in% x@group_b)
    )
  })
  dplyr::bind_rows(
    tibble::tibble(
      id = character(),
      label = character(),
      level = character(),
      by = character(),
      group_a = character(),
      group_b = character(),
      n_a = integer(),
      n_b = integer()
    ),
    unname(rows)
  )
}

.contrast_to_list <- function(contrast) {
  out <- list(
    id = contrast@id,
    level = contrast@level,
    by = contrast@by,
    group_a = contrast@group_a,
    group_b = contrast@group_b
  )
  .add_if_set(out, "label", contrast@label)
}
