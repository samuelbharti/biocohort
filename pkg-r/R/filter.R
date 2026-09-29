#' Keep a subset of a cohort's subjects or assays
#'
#' Filters a cohort's subject table and sample map together, so the result
#' stays a valid [Cohort]. Any loaded analysis table that has a `subject_id`
#' column is filtered to match. A table keyed by sample is also filtered to
#' the kept samples by `sample_id`: one whose registered spec has
#' `level = "sample"`, or one whose `sample_id` values are all sample ids of
#' the cohort. A `sample_id` column that holds other values is left alone.
#' A lazy arrow table from `load_analysis(lazy = TRUE)` is filtered by
#' `subject_id` without a read. The registry and paths are kept as they are.
#'
#' @param cohort A [Cohort] object.
#' @param ... Data-masked filter expressions evaluated against
#'   `cohort@subject_tbl`, as in [dplyr::filter()]. Optional.
#' @param subject_ids Optional character vector. Keep only these subject ids.
#' @param assays Optional character vector. Keep only sample rows with these
#'   assays.
#' @param drop_sample_ids Optional character vector. Remove sample rows with
#'   these sample ids. Unlike `subject_ids` and `assays`, which both keep a
#'   match, this one drops a match: it is the only way to remove specific
#'   samples without also naming every sample to keep.
#' @param drop_empty Logical. When `TRUE` (default), a subject left with no
#'   sample after the `assays`/`drop_sample_ids` filters is also removed from
#'   `subject_tbl`. When `FALSE`, such a subject is kept with no rows in
#'   `sample_map`.
#'
#' @return A new [Cohort]. The `cache` is reset, since it can hold loaded
#'   data or a translation result computed for the full set of subjects.
#'
#' @details
#' The five ways to narrow a cohort combine: `...` and `subject_ids` both
#' narrow `subject_tbl`, and `assays`/`drop_sample_ids` narrow `sample_map`.
#' `sample_map` is always restricted to the subjects that remain in
#' `subject_tbl` after `...` and `subject_ids`, regardless of `drop_empty`.
#'
#' @examples
#' data(example_cohort)
#'
#' # By an expression on subject_tbl
#' cohort_filter(example_cohort, species == "rat")
#'
#' # By explicit ids
#' cohort_filter(example_cohort, subject_ids = c("RAT001", "MOUSE001"))
#'
#' # By assay, dropping subjects left with no sample
#' cohort_filter(example_cohort, assays = "scrna")
#'
#' # By excluding specific sample ids (e.g. samples that failed QC)
#' bad_id <- samples(example_cohort)$sample_id[[1]]
#' cohort_filter(example_cohort, drop_sample_ids = bad_id)
#'
#' @seealso [subjects()], [samples()], [cohort_new()]
#' @export
cohort_filter <- function(
  cohort,
  ...,
  subject_ids = NULL,
  assays = NULL,
  drop_sample_ids = NULL,
  drop_empty = TRUE
) {
  if (!S7::S7_inherits(cohort, Cohort)) {
    cli::cli_abort("`cohort` must be a Cohort object.")
  }
  checkmate::assert_flag(drop_empty)

  subject_tbl <- .filter_subject_tbl(cohort@subject_tbl, subject_ids, ...)
  sample_map <- .filter_sample_map(
    cohort@sample_map,
    subject_tbl$subject_id,
    assays,
    drop_sample_ids
  )

  if (isTRUE(drop_empty)) {
    subject_tbl <- subject_tbl[
      subject_tbl$subject_id %in% unique(sample_map$subject_id),
      ,
      drop = FALSE
    ]
    sample_map <- sample_map[
      sample_map$subject_id %in% subject_tbl$subject_id,
      ,
      drop = FALSE
    ]
  }

  analyses <- .filter_analyses(cohort, subject_tbl, sample_map)

  if (length(cohort@cache) > 0) {
    cli::cli_inform(
      "Cleared cache; re-run load_analyses() or translate() as needed."
    )
  }

  S7::set_props(
    cohort,
    subject_tbl = tibble::as_tibble(subject_tbl),
    sample_map = tibble::as_tibble(sample_map),
    analyses = analyses,
    cache = list()
  )
}

# Filter each loaded analysis table to the kept subjects. A table whose
# registered spec has level "sample" is filtered to the kept samples too.
# The registry decides, so a sample_id column in any other table is left
# alone. A lazy arrow table is filtered by subject_id and stays lazy. Its
# ids are compared as text, since a parquet file often stores ids such as
# 1001 as integers, and arrow will not compare integers with text.
.filter_analyses <- function(cohort, subject_tbl, sample_map) {
  out <- cohort@analyses
  for (nm in names(out)) {
    tbl <- out[[nm]]
    if (.is_lazy_arrow(tbl) && "subject_id" %in% names(tbl)) {
      kept <- subject_tbl$subject_id
      out[[nm]] <- dplyr::filter(tbl, as.character(.data$subject_id) %in% kept)
      next
    }
    if (!is.data.frame(tbl)) {
      next
    }
    by_sample <- .keyed_by_sample(tbl, cohort@registry[[nm]], cohort@sample_map)
    if (!"subject_id" %in% names(tbl) && !by_sample) {
      next
    }
    keep <- rep(TRUE, nrow(tbl))
    if ("subject_id" %in% names(tbl)) {
      keep <- tbl$subject_id %in% subject_tbl$subject_id
    }
    if (by_sample) {
      # A row with no sample_id belongs to no sample, so the sample filter
      # leaves it to the subject filter above.
      keep <- keep &
        (is.na(tbl$sample_id) | tbl$sample_id %in% sample_map$sample_id)
    }
    out[[nm]] <- tbl[keep, , drop = FALSE]
  }
  out
}

# A table is keyed by sample when its spec has level "sample", or when it
# has a sample_id column whose every value is a sample id of the cohort
# before the filter. A sample_id column that holds other values, such as a
# vendor id, is left alone.
.keyed_by_sample <- function(tbl, spec, full_sample_map) {
  if (!"sample_id" %in% names(tbl)) {
    return(FALSE)
  }
  if (!is.null(spec) && spec@level == "sample") {
    return(TRUE)
  }
  ids <- tbl$sample_id[!is.na(tbl$sample_id)]
  length(ids) > 0 && all(as.character(ids) %in% full_sample_map$sample_id)
}

# An arrow Dataset or Table, or a query built on one, that has not been
# collected into a data frame.
.is_lazy_arrow <- function(x) {
  inherits(x, c("Dataset", "ArrowTabular", "arrow_dplyr_query"))
}

.filter_subject_tbl <- function(subject_tbl, subject_ids, ...) {
  dots <- rlang::enquos(...)
  if (length(dots) > 0) {
    subject_tbl <- dplyr::filter(subject_tbl, !!!dots)
  }
  if (!is.null(subject_ids)) {
    checkmate::assert_character(subject_ids, any.missing = FALSE)
    subject_tbl <- subject_tbl[
      subject_tbl$subject_id %in% subject_ids,
      ,
      drop = FALSE
    ]
  }
  subject_tbl
}

.filter_sample_map <- function(
  sample_map,
  kept_subject_ids,
  assays,
  drop_sample_ids = NULL
) {
  sample_map <- sample_map[
    sample_map$subject_id %in% kept_subject_ids,
    ,
    drop = FALSE
  ]
  if (!is.null(assays)) {
    checkmate::assert_character(assays, any.missing = FALSE)
    sample_map <- sample_map[sample_map$assay %in% assays, , drop = FALSE]
  }
  if (!is.null(drop_sample_ids)) {
    checkmate::assert_character(drop_sample_ids, any.missing = FALSE)
    sample_map <- sample_map[
      !sample_map$sample_id %in% drop_sample_ids,
      ,
      drop = FALSE
    ]
  }
  sample_map
}
