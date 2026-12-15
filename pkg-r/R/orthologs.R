#' @importFrom rlang .data %||%
NULL

# Registry of ortholog backends. Populated in .onLoad() (see zzz.R).
.ortholog_registry <- new.env(parent = emptyenv())

#' Register a gene-ortholog backend
#'
#' Adds a named ortholog backend so it can be selected by name in
#' [ortholog_genes()]. A backend maps genes from one species to another. The
#' package registers `"babelgene"` on load, and it is the default. Any
#' function with the signature described under `fn` can be registered.
#'
#' @param name Character scalar naming the backend.
#' @param fn A function with signature
#'   `function(features, from, to, gene_col, id_type, ...)` returning a list
#'   with two tibbles:
#'   - `mapped`: input rows that had at least one ortholog, carrying the
#'     `.feature_id` key and an `ortholog` column with the target-species id.
#'   - `unmapped`: input rows (carrying `.feature_id`) with no ortholog.
#'
#' @return Invisibly, the backend name.
#'
#' @examples
#' # A backend that upper-cases rodent symbols into human ones, used by name.
#' to_upper <- function(features, from, to, gene_col, id_type, ...) {
#'   mapped <- features
#'   mapped$ortholog <- toupper(mapped[[gene_col]])
#'   list(mapped = mapped, unmapped = features[0, , drop = FALSE])
#' }
#' register_ortholog_backend("to_upper", to_upper)
#' "to_upper" %in% ortholog_backends()
#'
#' genes <- data.frame(gene = c("Tp53", "Myc"))
#' ortholog_genes(genes, from = "rat", to = "human", backend = "to_upper")
#'
#' @seealso [ortholog_backends()], [ortholog_genes()], [ortholog_babelgene()]
#' @export
register_ortholog_backend <- function(name, fn) {
  checkmate::assert_string(name, min.chars = 1)
  checkmate::assert_function(fn)
  assign(name, fn, envir = .ortholog_registry)
  invisible(name)
}

#' List registered ortholog backends
#'
#' @return A character vector of registered backend names.
#'
#' @examples
#' ortholog_backends()
#'
#' @seealso [register_ortholog_backend()], [ortholog_genes()]
#' @export
ortholog_backends <- function() {
  sort(ls(envir = .ortholog_registry))
}

.get_ortholog_backend <- function(backend) {
  if (is.function(backend)) {
    return(backend)
  }
  checkmate::assert_string(backend, min.chars = 1)
  if (!exists(backend, envir = .ortholog_registry, inherits = FALSE)) {
    cli::cli_abort(
      c(
        "Unknown ortholog backend {.val {backend}}.",
        "i" = "Registered backends: {.val {ortholog_backends()}}."
      )
    )
  }
  get(backend, envir = .ortholog_registry, inherits = FALSE)
}

#' Map gene-level features to orthologs in another species
#'
#' Translates gene-level features (a table with a gene id column) from one
#' species to another via a registered ortholog backend. Returns a
#' [TranslationResult] retaining both mapped and unmapped rows, so loss is
#' explicit.
#'
#' @param features A data.frame or tibble with one column of gene ids
#'   (`gene_col`). Other columns (e.g. expression values) are preserved on the
#'   `mapped` rows alongside the new `ortholog` column.
#' @param from,to Character scalars naming the source and target species (e.g.
#'   `"human"`, `"mouse"`, `"rat"`). Both required.
#' @param gene_col Name of the column in `features` holding gene ids.
#'   Defaults to `"gene"`.
#' @param id_type Id type: one of `"symbol"`, `"entrez"`, `"ensembl"`.
#' @param backend Either the name of a registered backend (see
#'   [ortholog_backends()]) or a backend function. Defaults to `"babelgene"`.
#' @param ... Additional arguments passed to the backend.
#'
#' @return A [TranslationResult]. `mapped` contains the input columns plus an
#'   `ortholog` column with target-species ids (one input gene may yield
#'   multiple ortholog rows).
#'
#' @details
#' Ortholog mapping is many-to-many in general: a gene may have zero, one, or
#' several orthologs. Check [translation_stats()] and the `unmapped` table
#' instead of assuming a one-to-one match.
#'
#' @examples
#' features <- data.frame(
#'   gene = c("TP53", "MYC", "NOT_A_GENE"),
#'   expr = c(1.2, 3.4, 5.6)
#' )
#' # Illustrative in-memory backend (uppercases to a fake "ortholog"):
#' backend <- function(features, from, to, gene_col, id_type, ...) {
#'   ok <- features[[gene_col]] != "NOT_A_GENE"
#'   mapped <- features[ok, , drop = FALSE]
#'   mapped$ortholog <- tolower(mapped[[gene_col]])
#'   list(mapped = mapped, unmapped = features[!ok, , drop = FALSE])
#' }
#' ortholog_genes(features, from = "human", to = "mouse", backend = backend)
#'
#' @seealso [translate()], [ortholog_babelgene()], [TranslationResult]
#' @export
ortholog_genes <- function(
  features,
  from,
  to,
  gene_col = "gene",
  id_type = c("symbol", "entrez", "ensembl"),
  backend = "babelgene",
  ...
) {
  if (!is.data.frame(features)) {
    cli::cli_abort("`features` must be a data.frame or tibble.")
  }
  checkmate::assert_string(from, min.chars = 1)
  checkmate::assert_string(to, min.chars = 1)
  checkmate::assert_string(gene_col, min.chars = 1)
  id_type <- match.arg(id_type)

  if (!gene_col %in% names(features)) {
    cli::cli_abort(
      "`features` must contain the gene column {.field {gene_col}}."
    )
  }

  features <- tibble::as_tibble(features)
  features$.feature_id <- seq_len(nrow(features))

  backend_name <- if (is.character(backend)) backend else "custom"
  fn <- .get_ortholog_backend(backend)

  out <- fn(features, from, to, gene_col, id_type, ...)
  if (!is.list(out) || !all(c("mapped", "unmapped") %in% names(out))) {
    cli::cli_abort(
      "Ortholog backend must return a list with `mapped` and `unmapped`."
    )
  }
  if (!".feature_id" %in% names(out$mapped)) {
    cli::cli_abort(
      "Backend `mapped` output must include a `.feature_id` column."
    )
  }

  mapped <- tibble::as_tibble(out$mapped)
  unmapped <- tibble::as_tibble(out$unmapped)

  n_input <- nrow(features)
  mapped_ids <- unique(mapped$.feature_id)
  n_mapped <- length(mapped_ids)
  per_id <- as.integer(table(mapped$.feature_id))
  n_multi <- sum(per_id > 1)

  stats <- list(
    n_input = n_input,
    n_mapped = n_mapped,
    n_unmapped = n_input - n_mapped,
    n_multi = n_multi
  )

  TranslationResult(
    mapped = mapped,
    unmapped = unmapped,
    from = from,
    to = to,
    backend = backend_name,
    stats = stats
  )
}

#' Ortholog backend backed by babelgene
#'
#' Gene-ortholog backend using the offline \pkg{babelgene} package, which ships
#' precomputed orthologs between human and a range of model organisms. This is
#' the default backend for [ortholog_genes()].
#'
#' @param features A tibble of features with a gene column and a `.feature_id`
#'   key (supplied by [ortholog_genes()]).
#' @param from,to Source and target species (e.g. `"human"`, `"mouse"`,
#'   `"rat"`). babelgene is human-centric, so model-to-model mappings (e.g.
#'   rat-to-mouse) are routed through human.
#' @param gene_col Name of the gene id column.
#' @param id_type One of `"symbol"`, `"entrez"`, `"ensembl"`.
#' @param cache Optional path to a TSV file caching prior lookups. When
#'   given, a gene already in the file is read from there instead of
#'   queried again, and a newly queried gene is appended for next time. The
#'   cache is shared across `from`/`to`/`id_type` combinations in one file.
#'   A cache from biocohort 0.1.1 holds human ids for a mapping between two
#'   non-human species. Those rows are ignored with a warning, looked up
#'   again, and dropped from the file on the next write.
#' @param ... Passed to [babelgene::orthologs()] (e.g. `min_support`, `top`).
#'
#' @return A list with `mapped` and `unmapped` tibbles.
#'
#' @examples
#' if (requireNamespace("babelgene", quietly = TRUE)) {
#'   feats <- tibble::tibble(gene = c("TP53", "MYC"), .feature_id = 1:2)
#'   out <- ortholog_babelgene(
#'     feats,
#'     from = "human",
#'     to = "mouse",
#'     gene_col = "gene",
#'     id_type = "symbol"
#'   )
#'   out$mapped
#' }
#'
#' @seealso [ortholog_genes()]
#' @export
ortholog_babelgene <- function(
  features,
  from,
  to,
  gene_col,
  id_type,
  cache = NULL,
  ...
) {
  if (!requireNamespace("babelgene", quietly = TRUE)) {
    cli::cli_abort(
      c(
        "The {.val babelgene} backend requires the {.pkg babelgene} package.",
        "i" = "Install it with {.code install.packages(\"babelgene\")}."
      )
    )
  }

  genes <- as.character(features[[gene_col]])
  map <- .babelgene_map_cached(
    unique(genes[!is.na(genes)]),
    from,
    to,
    id_type,
    cache,
    ...
  )

  features[[gene_col]] <- as.character(features[[gene_col]])
  mapped <- dplyr::inner_join(
    features,
    map,
    by = stats::setNames("input_id", gene_col),
    relationship = "many-to-many"
  )
  mapped <- dplyr::rename(mapped, ortholog = "target_id")

  unmapped_ids <- setdiff(features$.feature_id, mapped$.feature_id)
  unmapped <- features[features$.feature_id %in% unmapped_ids, , drop = FALSE]

  list(
    mapped = tibble::as_tibble(mapped),
    unmapped = tibble::as_tibble(unmapped)
  )
}

# Read what is already cached for this from/to/id_type, query babelgene only
# for the genes not already there, append the new lookups to the file, and
# return the combined mapping restricted to `genes`.
.babelgene_map_cached <- function(genes, from, to, id_type, cache, ...) {
  if (is.null(cache)) {
    return(.babelgene_map(genes, from, to, id_type, ...))
  }
  checkmate::assert_string(cache, min.chars = 1)

  cached <- .read_babelgene_cache(cache, from, to, id_type)
  to_query <- setdiff(genes, cached$input_id)

  fresh <- if (length(to_query) > 0) {
    .babelgene_map(to_query, from, to, id_type, ...)
  } else {
    cached[0, , drop = FALSE]
  }
  if (nrow(fresh) > 0) {
    .write_babelgene_cache(cache, from, to, id_type, fresh)
  }

  combined <- dplyr::bind_rows(cached, fresh)
  combined[combined$input_id %in% genes, , drop = FALSE]
}

.babelgene_cache_cols <- c("from", "to", "id_type", "input_id", "target_id")

# Written in a `version` column of the cache. Files from biocohort 0.1.1 have
# no such column, and their rows for a pair of non-human species hold human
# ids, so those rows are never reused.
.babelgene_cache_version <- "2"

.is_model_pair <- function(from, to) {
  tolower(from) != "human" & tolower(to) != "human"
}

.read_babelgene_cache <- function(path, from, to, id_type) {
  if (!fs::file_exists(path)) {
    return(.empty_babelgene_map())
  }
  cached <- readr::read_tsv(
    path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  missing <- setdiff(.babelgene_cache_cols, names(cached))
  if (length(missing) > 0) {
    cli::cli_abort(
      c(
        "{.path {path}} is not a babelgene cache file.",
        "i" = "Missing column{?s}: {.field {missing}}."
      )
    )
  }
  cached <- cached[
    cached$from == from & cached$to == to & cached$id_type == id_type,
    ,
    drop = FALSE
  ]
  if (!"version" %in% names(cached)) {
    cached$version <- rep(NA_character_, nrow(cached))
  }
  stale <- is.na(cached$version) & .is_model_pair(from, to)
  if (any(stale)) {
    cli::cli_warn(
      c(
        "Ignoring {sum(stale)} cached row{?s} for {from} to {to} in
         {.path {path}}.",
        "i" = "biocohort 0.1.1 cached human ids for a mapping between two
               non-human species. These genes are looked up again."
      )
    )
    cached <- cached[!stale, , drop = FALSE]
  }
  tibble::as_tibble(cached[, c("input_id", "target_id"), drop = FALSE])
}

.write_babelgene_cache <- function(path, from, to, id_type, fresh) {
  rows <- tibble::tibble(
    from = from,
    to = to,
    id_type = id_type,
    input_id = fresh$input_id,
    target_id = fresh$target_id,
    version = .babelgene_cache_version
  )
  if (!fs::file_exists(path)) {
    readr::write_tsv(rows, path)
    return(invisible(path))
  }
  old <- readr::read_tsv(
    path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  had_version <- "version" %in% names(old)
  if (!had_version) {
    old$version <- rep(NA_character_, nrow(old))
  }
  stale <- is.na(old$version) & .is_model_pair(old$from, old$to)
  if (had_version && !any(stale)) {
    readr::write_tsv(rows, path, append = TRUE)
    return(invisible(path))
  }
  # Drop the rows that biocohort 0.1.1 cached with human ids, which a file
  # from 0.1.1 holds and 0.1.1 can still append to a newer file, and write
  # the file again with a version column.
  old <- old[!stale, c(.babelgene_cache_cols, "version")]
  readr::write_tsv(dplyr::bind_rows(old, rows), path, na = "")
  invisible(path)
}

.empty_babelgene_map <- function() {
  tibble::tibble(input_id = character(), target_id = character())
}

# Join a from -> human map to a human -> to map, giving from -> to. The
# human ids get their own name first, so the result never carries the human
# id in `target_id`.
.chain_maps <- function(a, b) {
  names(a) <- c("input_id", "human_id")
  names(b) <- c("human_id", "target_id")
  m <- merge(a, b, by = "human_id")
  unique(data.frame(
    input_id = as.character(m$input_id),
    target_id = as.character(m$target_id),
    stringsAsFactors = FALSE
  ))
}

# Map a set of gene ids from `from` to `to` via babelgene, returning a
# data.frame(input_id, target_id). babelgene is human-centric, so non-human
# source/target pairs are pivoted through human.
.babelgene_map <- function(genes, from, to, id_type, ...) {
  col <- id_type
  hcol <- paste0("human_", id_type)

  pull <- function(tbl, a, b) {
    d <- data.frame(
      input_id = as.character(tbl[[a]]),
      target_id = as.character(tbl[[b]]),
      stringsAsFactors = FALSE
    )
    d <- d[
      !is.na(d$input_id) &
        !is.na(d$target_id) &
        d$input_id != "" &
        d$target_id != "",
      ,
      drop = FALSE
    ]
    unique(d)
  }

  if (tolower(from) == "human") {
    tbl <- babelgene::orthologs(genes = genes, species = to, human = TRUE, ...)
    pull(tbl, hcol, col)
  } else if (tolower(to) == "human") {
    tbl <- babelgene::orthologs(
      genes = genes,
      species = from,
      human = FALSE,
      ...
    )
    pull(tbl, col, hcol)
  } else {
    s1 <- babelgene::orthologs(
      genes = genes,
      species = from,
      human = FALSE,
      ...
    )
    a <- pull(s1, col, hcol) # model(from) -> human
    s2 <- babelgene::orthologs(
      genes = unique(a$target_id),
      species = to,
      human = TRUE,
      ...
    )
    b <- pull(s2, hcol, col) # human -> model(to)
    .chain_maps(a, b)
  }
}
