#' Convert a path from its relative position within a resrepo
#'
#' Given a path relative to the root of a resrepo (e.g. `/data/raw/default`), it
#' returns the full path to it. It works both on files and directories. The
#' first level directories can be shortened to the first letter, so
#' `/r/cleaning` will be expanded to `/results/cleaning`. The same applies for
#' the second level directories within `/data`: `/d/r/` becomes `/data/raw/`
#' and `/d/i/` becomes `/data/intermediate/`. The leading slash is optional
#' (`data/raw` and `d/r/` work too), and the returned path never has a double
#' slash after the root of the repository.
#'
#' @param path directory within a resrepo
#' @param version version of the data to use (only valid if the path starts with
#'   "/data" or the relevant shortcut). The path is then within that version in
#'   `versions`, e.g. `/data/raw/original` with version `starting` becomes
#'   `versions/starting/raw/original`.
#' @param check_exists boolean whether we should check if it exists
#'
#' @export

path_resrepo <- function(path, version = NULL, check_exists = FALSE) {
  # first find the repo path
  git_root <- find_git_root()
  # keep the paths as given, for the error message
  input_path <- path
  # drop any leading slashes: the path is always within the repository, and
  # a leading slash gave a double slash in the result (".../repo//data/raw")
  # and stopped the shortcuts below from working without it
  path <- sub(pattern = "^/+", "", path)
  # shortcuts
  path <- sub(pattern = "^d/", "data/", path)
  path <- sub(pattern = "^data/r/", "data/raw/", path)
  path <- sub(pattern = "^data/i/", "data/intermediate/", path)
  path <- sub(pattern = "^r/", "results/", path)
  path <- sub(pattern = "^c/", "code/", path)
  path <- sub(pattern = "^w/", "writing/", path)

  # if version is specified
  if (!is.null(version)) {
    # check this version exists
    if (!version_exists(version)) {
      stop("Version ", version, " does not exist in 'versions'")
    }
    # check that path is data/ or inside data/ (with or without leading /)
    if (!all(grepl("^/?data(/|$)", path))) {
      stop("version can only be specified for paths starting with /data")
    }
    # remove the data prefix (versions/<version>/ holds raw/ and
    # intermediate/ directly, without data/)
    version_file_path <- stringr::str_remove(path, "^/?data/?")
    # add the version prefix (bare /data gives versions/<version>)
    path <- ifelse(
      nzchar(version_file_path),
      as.character(fs::path("versions", version, version_file_path)),
      as.character(fs::path("versions", version))
    )
  }

  # add the resrepo path
  # NB. produces double backslashes
  full_path <- file.path(normalizePath(git_root), path)
  full_path <- gsub(
    "\\\\", "/",
    # sanitize path: convert any double backslashes
    # to single forward slashes
    full_path
  )

  # check it exists (every path in a vector must exist)
  if (check_exists) {
    missing_paths <- !dir.exists(full_path) & !file.exists(full_path)
    if (any(missing_paths)) {
      stop(
        "path ", paste(input_path[missing_paths], collapse = ", "),
        " does not exist in this repository"
      )
    }
  }
  return(full_path)
}
