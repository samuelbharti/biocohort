#' @importFrom rlang .data
NULL

#' Validate and structure a long-format sample manifest
#'
#' Validates a tidy, long-format manifest (one row per sample) and structures it
#' into a subject metadata table and a canonical long-format sample map. The
#' design is deliberately species- and assay-agnostic: any organism and any
#' assay (WGS, WES, ATAC-seq, bulk RNA, single-cell, ...) are represented as
#' values, never as bespoke columns or per-assay tables.
#'
#' @param manifest A data.frame or tibble in **long format**, one row per
#'   sample. Required columns:
#'   - `subject_id` (character; coerced): subject the sample belongs to.
#'   - `assay` (character; coerced): assay type, e.g. `"wgs"`, `"wes"`,
#'     `"atac"`, `"bulk_rna"`, `"scrna"`.
#'   - `sample_id` (character; coerced): unique sample identifier.
#'
#'   Optional sample-level columns:
#'   - `role` (character): role of the sample within its assay, e.g. `"tumor"`,
#'     `"normal"`. Defaults to `NA` when absent.
#'   - A column named in `sample_cols`, or recognized by name (see Details).
#'
#'   Any remaining columns (e.g. `species`, `sex`, `strain`, `genotype`,
#'   `cohort`, `timepoint`, `notes`) are treated as **subject-level metadata**,
#'   coerced to character, and must agree within a `subject_id` (see
#'   `missing_is_conflict`).
#'
#' @param sample_cols Optional character vector naming additional columns to
#'   keep at the sample level (in `sample_map`) rather than treat as
#'   subject-level metadata. Use it for a column that varies per sample but
#'   is not one of the columns [validate_manifest()] already recognizes.
#'
#' @param species Optional character scalar. When `manifest` has no `species`
#'   column, this value fills one. Ignored when `manifest` already has a
#'   `species` column. Defaults to `NULL` (no column added).
#'
#' @param allow_duplicates Logical. If `FALSE` (default), a repeated
#'   `sample_id` raises an error. If `TRUE`, duplicates are kept.
#'
#' @param unique_by The columns that must identify a sample. `"sample_id"`
#'   (default) means a sample id is unique across the whole manifest.
#'   `c("assay", "sample_id")` lets one sample id repeat across assays, for
#'   example the RNA and the protein sample of one draw, and still rejects a
#'   repeat inside one assay.
#'
#' @param missing_is_conflict Logical. If `FALSE` (default), a subject whose
#'   rows hold a value in one row and a missing value in another is not a
#'   conflict: the given value fills the subject row. If `TRUE`, that is a
#'   conflict, as it was in biocohort 0.1.1.
#'
#' @return A list with three elements:
#'   - `subject_tbl`: Tibble with one row per `subject_id` containing the
#'     subject-level metadata columns, all character.
#'   - `sample_map`: Canonical long-format tibble with columns `subject_id`,
#'     `assay`, `sample_id`, `role`, and any recognized or declared extra
#'     sample-level columns, all character.
#'   - `completeness_tbl`: Tibble with one row per `subject_id` x `assay`
#'     summarizing the number of samples (`n_samples`).
#'
#' @details
#' Every column is coerced to character, so a numeric, logical, or factor
#' column never reaches [cohort_new()] in a form that would fail there.
#' Empty strings are treated as missing. Every sample row must carry a
#' non-missing `subject_id`, `assay`, and `sample_id`.
#'
#' Beyond the four canonical columns, these names are always kept at the
#' sample level when present: `specimen_id`, `library_id`, `vendor_id`,
#' `replicate`, `lane`, `run`, `flowcell`, `strandedness`, `fastq_1`,
#' `fastq_2`, `bam`, `cram`, `vcf`, `matrix_dir`, `h5`, `qc_status`, and
#' `qc_reason`. Add any other column that varies per sample with
#' `sample_cols`; a column that varies within a subject but is not
#' recognized or declared raises the conflicting-metadata error below.
#'
#' `species`, when present (in the manifest or filled from the `species`
#' argument), is lower-cased so that `"Rat"` and `"rat"` are the same
#' subject-level value. Any species value is allowed; the manifest layer
#' does not restrict it to a fixed list of organisms.
#'
#' A subject-level column may be missing in some rows of a subject, for
#' example when the manifest was stacked from sheets that do not all carry
#' `sex`. The one given value then fills the subject row. Two different given
#' values are always a conflict.
#'
#' `subject_id`, `sample_id`, `assay`, and `role` are kept as written, so a
#' value with a space at the start or the end, or two values that differ
#' only by letter case (`"R1"` and `"r1"`, `"WES"` and `"wes"`), are an
#' error: each spelling would count as a different subject, sample, assay,
#' or role. Nothing is rewritten, since analysis specs and sample sheet
#' templates match these values as written.
#'
#' `sample_id` must be unique across the whole manifest, not only within a
#' subject or assay, unless `unique_by = c("assay", "sample_id")` lets it
#' repeat across assays, or `allow_duplicates = TRUE` turns the check off.
#'
#' Per-assay wide views (e.g. tumor/normal pairs) are not part of the core
#' contract; derive them on demand from `sample_map` with [sample_pairs()].
#'
#' @examples
#' manifest <- data.frame(
#'   subject_id = c("RAT001", "RAT001", "MOUSE1", "HUM01"),
#'   species = c("rat", "rat", "mouse", "human"),
#'   assay = c("wes", "wes", "atac", "wgs"),
#'   sample_id = c("WES_T1", "WES_N1", "ATAC_1", "WGS_T1"),
#'   role = c("tumor", "normal", NA, "tumor"),
#'   fastq_1 = c("t1_R1.fq.gz", "n1_R1.fq.gz", "a1_R1.fq.gz", "g1_R1.fq.gz"),
#'   stringsAsFactors = FALSE
#' )
#'
#' parsed <- validate_manifest(manifest)
#' parsed$subject_tbl
#' parsed$sample_map
#' parsed$completeness_tbl
#'
#' @seealso [manifest_problems()] for every problem as a table,
#'   [read_manifest_csv()] for reading a manifest from CSV,
#'   [cohort_new()] for creating a Cohort from manifest data
#' @export
validate_manifest <- function(
  manifest,
  sample_cols = NULL,
  species = NULL,
  allow_duplicates = FALSE,
  missing_is_conflict = FALSE,
  unique_by = "sample_id"
) {
  if (!is.null(sample_cols)) {
    checkmate::assert_character(sample_cols, min.chars = 1, any.missing = FALSE)
  }
  checkmate::assert_flag(missing_is_conflict)
  unique_by <- .check_unique_by(unique_by)

  manifest <- .coerce_manifest(manifest, species)
  .check_manifest_keys(manifest)
  .check_id_spelling(manifest)
  sample_level_cols <- .sample_level_cols(manifest, sample_cols)

  subject_tbl <- .split_subject_tbl(
    manifest,
    sample_level_cols,
    missing_is_conflict
  )
  sample_map <- .build_sample_map(manifest, sample_level_cols)
  .check_sample_duplicates(sample_map, allow_duplicates, unique_by)
  completeness_tbl <- .manifest_completeness_tbl(sample_map)

  list(
    subject_tbl = subject_tbl,
    sample_map = sample_map,
    completeness_tbl = completeness_tbl
  )
}

# Check the input is a data.frame, has the three required key columns, fills
# `role` and (optionally) `species` when absent, and coerces every column to
# character. species, once present, is also lower-cased.
.coerce_manifest <- function(manifest, species) {
  if (!is.data.frame(manifest)) {
    cli::cli_abort("`manifest` must be a data.frame or tibble.")
  }
  manifest <- tibble::as_tibble(manifest)

  required_cols <- c("subject_id", "assay", "sample_id")
  missing_cols <- setdiff(required_cols, names(manifest))
  if (length(missing_cols) > 0) {
    cli::cli_abort(
      c(
        "`manifest` is missing required columns.",
        "i" = "Missing: {.field {missing_cols}}.",
        "i" = "A manifest is long-format with one row per sample."
      )
    )
  }

  if (!"role" %in% names(manifest)) {
    manifest$role <- NA_character_
  }
  if (!is.null(species) && !"species" %in% names(manifest)) {
    checkmate::assert_string(species, min.chars = 1)
    manifest$species <- species
  }

  for (col in names(manifest)) {
    manifest[[col]] <- .as_chr_na(manifest[[col]])
  }

  if ("species" %in% names(manifest)) {
    manifest$species <- .normalize_species(manifest$species)
  }

  manifest
}

# Every sample row needs a non-missing subject_id, assay, and sample_id.
.check_manifest_keys <- function(manifest) {
  incomplete <- which(
    is.na(manifest$subject_id) |
      is.na(manifest$assay) |
      is.na(manifest$sample_id)
  )
  if (length(incomplete) > 0) {
    cli::cli_abort(
      c(
        "`manifest` has rows with missing `subject_id`, `assay`, or `sample_id`.",
        "i" = "Offending row{?s}: {toString(incomplete)}."
      )
    )
  }
  invisible(manifest)
}

# The key columns whose spelling is checked: a space at either end, or two
# values that differ only by letter case, would make a new subject, sample,
# assay, or role in silence.
.spelled_cols <- c("subject_id", "sample_id", "assay", "role")

# One row per spelling problem: the column, the kind ("space" or "case"),
# and the values involved.
.id_spelling_problems <- function(manifest) {
  rows <- list()
  for (col in intersect(.spelled_cols, names(manifest))) {
    values <- unique(manifest[[col]][!is.na(manifest[[col]])])
    spaced <- values[values != trimws(values)]
    if (length(spaced) > 0) {
      rows[[length(rows) + 1]] <- tibble::tibble(
        column = col,
        kind = "space",
        values = sprintf("'%s'", spaced)
      )
    }
    folded <- tolower(trimws(values))
    clashing <- unique(folded[duplicated(folded)])
    for (key in clashing) {
      group <- values[folded == key]
      # "R1" and "R1 " differ by a space only, which the check above names.
      if (length(unique(trimws(group))) < 2) {
        next
      }
      rows[[length(rows) + 1]] <- tibble::tibble(
        column = col,
        kind = "case",
        values = paste(group, collapse = " / ")
      )
    }
  }
  dplyr::bind_rows(
    tibble::tibble(
      column = character(),
      kind = character(),
      values = character()
    ),
    rows
  )
}

# Error when an id, an assay, or a role has a space at either end, or when
# two of them differ only by letter case. Nothing is rewritten: the analysis
# specs and sheet templates key on these values as written.
.check_id_spelling <- function(manifest) {
  problems <- .id_spelling_problems(manifest)
  if (nrow(problems) == 0) {
    return(invisible(manifest))
  }
  spaced <- problems[problems$kind == "space", , drop = FALSE]
  cased <- problems[problems$kind == "case", , drop = FALSE]
  bullets <- c(
    if (nrow(spaced) > 0) {
      c(
        "i" = sprintf(
          "A space at the start or the end: %s.",
          toString(.head_ids_verbatim(paste(spaced$column, spaced$values)))
        )
      )
    },
    if (nrow(cased) > 0) {
      c(
        "i" = sprintf(
          "Values that differ only by letter case: %s.",
          toString(.head_ids_verbatim(paste(cased$column, cased$values)))
        )
      )
    }
  )
  cli::cli_abort(
    c(
      "`manifest` has ids spelled two ways.",
      bullets,
      "i" = "Each spelling would count as a different subject, sample, assay, or role.",
      "i" = "Fix the manifest, or use {.fn apply_corrections}."
    )
  )
}

# The manifest columns treated as sample-level: the three fixed key columns
# (assay, sample_id, role; subject_id is handled separately as it is also
# the subject_tbl key), plus any recognized or user-declared column that is
# actually present in the manifest.
.sample_level_cols <- function(manifest, sample_cols) {
  present <- names(manifest)
  unique(c(
    intersect(.manifest_key_cols, present),
    intersect(.known_sample_cols, present),
    intersect(sample_cols, present)
  ))
}

# One row per subject, from every subject-level column (everything not
# classified as sample-level). Errors when a subject's rows disagree, naming
# the subject and the columns that differ.
.split_subject_tbl <- function(
  manifest,
  sample_level_cols,
  missing_is_conflict = FALSE
) {
  subject_meta_cols <- setdiff(names(manifest), sample_level_cols)
  subject_wide <- dplyr::select(manifest, dplyr::all_of(subject_meta_cols))

  conflicts <- .check_subject_conflicts(
    subject_wide,
    na_rm = !missing_is_conflict
  )
  if (length(conflicts) > 0) {
    rule <- if (missing_is_conflict) {
      "A subject-level column must not hold two values, or a value and a missing value, for one subject."
    } else {
      "A subject-level column must not hold two different values for one subject."
    }
    cli::cli_abort(
      c(
        "`manifest` has conflicting subject-level metadata.",
        "i" = "Subject and column{?s} that vary: {toString(conflicts)}.",
        "i" = rule,
        "i" = "If a column varies per sample, pass it in `sample_cols`."
      )
    )
  }

  dplyr::relocate(.collapse_subjects(subject_wide), "subject_id")
}

# One row per subject, in first-seen order. Each column takes the subject's
# first value that is not missing, or NA when every row is missing. Run it
# after the conflict check, so the given values of a subject already agree.
# Indexing keeps each column's type.
.collapse_subjects <- function(subject_wide) {
  ids <- subject_wide$subject_id
  rows <- unname(split(seq_along(ids), factor(ids, levels = unique(ids))))
  out <- subject_wide[vapply(rows, `[[`, integer(1), 1L), , drop = FALSE]
  for (col in setdiff(names(subject_wide), "subject_id")) {
    x <- subject_wide[[col]]
    pick <- vapply(rows, .first_given, integer(1), x = x)
    out[[col]] <- x[pick]
  }
  out
}

# The first row of `rows` where `x` is not missing, else the first row.
.first_given <- function(rows, x) {
  given <- rows[!is.na(x[rows])]
  if (length(given) > 0) given[[1]] else rows[[1]]
}

# One message per subject_id naming the columns (other than subject_id) that
# hold more than one distinct value for that subject. character() when none.
# With na_rm = TRUE a missing value does not count as a value.
.check_subject_conflicts <- function(subject_wide, na_rm = FALSE) {
  rows <- .subject_conflict_rows(subject_wide, na_rm)
  if (nrow(rows) == 0) {
    return(character())
  }
  ids <- unique(rows$subject_id)
  msgs <- vapply(
    ids,
    function(id) {
      sprintf("%s (%s)", id, toString(rows$column[rows$subject_id == id]))
    },
    character(1)
  )
  .head_ids_verbatim(unname(msgs))
}

# One row per subject and column that hold more than one value, with the
# values joined by " / ". Subjects in sorted order, columns in table order.
.subject_conflict_rows <- function(subject_wide, na_rm = FALSE) {
  empty <- tibble::tibble(
    subject_id = character(),
    column = character(),
    values = character()
  )
  other_cols <- setdiff(names(subject_wide), "subject_id")
  if (length(other_cols) == 0 || nrow(subject_wide) == 0) {
    return(empty)
  }

  by_subject <- subject_wide |>
    dplyr::group_by(.data$subject_id) |>
    dplyr::summarise(
      dplyr::across(
        dplyr::all_of(other_cols),
        function(x) dplyr::n_distinct(x, na.rm = na_rm)
      ),
      .groups = "drop"
    )
  hits <- which(as.matrix(by_subject[other_cols]) > 1, arr.ind = TRUE)
  if (nrow(hits) == 0) {
    return(empty)
  }
  hits <- hits[order(hits[, "row"], hits[, "col"]), , drop = FALSE]
  ids <- by_subject$subject_id[hits[, "row"]]
  cols <- other_cols[hits[, "col"]]
  values <- mapply(
    function(id, col) {
      x <- unique(subject_wide[[col]][subject_wide$subject_id == id])
      if (na_rm) {
        x <- x[!is.na(x)]
      }
      paste(ifelse(is.na(x), "NA", as.character(x)), collapse = " / ")
    },
    ids,
    cols
  )
  tibble::tibble(subject_id = ids, column = cols, values = unname(values))
}

# Like .head_ids() but the input is already a vector of formatted strings.
.head_ids_verbatim <- function(x, n = 5) {
  if (length(x) > n) {
    return(c(x[seq_len(n)], "..."))
  }
  x
}

# The canonical long-format sample map: subject_id, assay, sample_id, role,
# then any recognized or declared extra sample-level column, in that order.
.build_sample_map <- function(manifest, sample_level_cols) {
  extra_cols <- setdiff(sample_level_cols, .manifest_key_cols)
  cols <- c("subject_id", "assay", "sample_id", "role", extra_cols)
  dplyr::select(manifest, dplyr::all_of(cols))
}

# `unique_by` is "sample_id" or the pair assay and sample_id, in that order.
.check_unique_by <- function(unique_by) {
  checkmate::assert_character(unique_by, min.len = 1, any.missing = FALSE)
  if (identical(unique_by, "sample_id")) {
    return(unique_by)
  }
  if (setequal(unique_by, c("assay", "sample_id")) && length(unique_by) == 2) {
    return(c("assay", "sample_id"))
  }
  cli::cli_abort(
    "`unique_by` must be {.val sample_id} or {.code c(\"assay\", \"sample_id\")}."
  )
}

# A sample must be unique by `unique_by` unless duplicates are explicitly
# allowed. Names the duplicated ids, and the subjects involved when the same
# sample_id sits under more than one subject.
.check_sample_duplicates <- function(
  sample_map,
  allow_duplicates,
  unique_by = "sample_id"
) {
  if (allow_duplicates) {
    return(invisible(NULL))
  }

  dups <- .duplicate_samples(sample_map, unique_by)
  if (nrow(dups) == 0) {
    return(invisible(NULL))
  }

  label <- ifelse(
    is.na(dups$assay),
    dups$sample_id,
    sprintf("%s in %s", dups$sample_id, dups$assay)
  )
  detail <- ifelse(
    dups$n_subjects > 1,
    sprintf("%s (subjects %s)", label, dups$subject_ids),
    label
  )
  detail <- .head_ids_verbatim(detail)

  across_assays <- identical(unique_by, "sample_id") &&
    !anyDuplicated(paste(sample_map$assay, sample_map$sample_id, sep = "\r"))
  hint <- if (across_assays) {
    "A sample id may repeat across assays with `unique_by = c(\"assay\", \"sample_id\")`."
  } else {
    "Set `allow_duplicates = TRUE` to permit duplicates."
  }
  cli::cli_abort(
    c(
      "`manifest` has duplicate samples.",
      "i" = "Duplicate sample_id{?s}: {toString(detail)}.",
      "i" = hint
    )
  )
}

# One row per sample that repeats under `unique_by`, with the subjects
# that hold it. Under c("assay", "sample_id") the subjects come from the
# rows of that assay only, and `assay` names it; otherwise `assay` is NA.
.duplicate_samples <- function(sample_map, unique_by = "sample_id") {
  key <- do.call(paste, c(unname(as.list(sample_map[unique_by])), sep = "\r"))
  dup_keys <- unique(key[duplicated(key)])
  first <- match(dup_keys, key)
  holders <- lapply(dup_keys, function(k) {
    unique(sample_map$subject_id[key == k])
  })
  assay <- if ("assay" %in% unique_by) {
    sample_map$assay[first]
  } else {
    rep(NA_character_, length(first))
  }
  tibble::tibble(
    sample_id = sample_map$sample_id[first],
    assay = assay,
    subject_ids = vapply(holders, toString, character(1)),
    n_subjects = lengths(holders)
  )
}

# One row per subject_id x assay, with the sample count.
.manifest_completeness_tbl <- function(sample_map) {
  sample_map |>
    dplyr::group_by(.data$subject_id, .data$assay) |>
    dplyr::summarise(n_samples = dplyr::n(), .groups = "drop")
}
