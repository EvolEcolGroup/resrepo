#' Get versions of data currently in use
#'
#' This returns the versions of the raw and intermediate data that are currently
#' in use. This is determined by the information in
#' "data/version_meta/raw_in_use.meta" and
#' "data/version_meta/intermediate_in_use.meta", which can be cross-checked with
#' the links in the `data` directory. This function assumes that the current
#' working directory is within a `resrepo` repository
#'
#' @param check_links If TRUE, check that the links in the `data` directory are
#'   correct
#' @return A list with elements `raw` and `intermediate`, which are the
#'   versions of the raw and intermediate data currently in use.
#' @export

get_versions_in_use <- function(check_links = TRUE) {
  # read the current version
  raw_in_use <- readLines(path_resrepo("data/version_meta/raw_in_use.meta"))
  intermediate_in_use <- readLines(path_resrepo(
    "data/version_meta/intermediate_in_use.meta"
  ))
  # check that the version exists
  if (!version_exists(raw_in_use, quiet = FALSE)) {
    stop("The raw version ", raw_in_use, " does not exist!")
  }
  if (!version_exists(intermediate_in_use, quiet = FALSE)) {
    stop("The intermediate version ", intermediate_in_use, " does not exist!")
  }
  # check the links
  if (check_links) {
    # check that the data paths are NOT directories (they should be a link
    # or not exist)
    if (dir.exists(path_resrepo("data/raw")) &&
      !fs::is_link(path_resrepo("data/raw"))) { # nolint
      stop("data/raw should not be a directory, but a link to a directory")
    }
    if (dir.exists(path_resrepo("data/intermediate")) &&
      !fs::is_link(path_resrepo("data/intermediate"))) { # nolint
      stop(
        "data/intermediate should not be a directory, but ",
        "a link to a directory"
      )
    }

    # make the paths for data dirs to the version
    version_raw_path <- path_resrepo(paste0("versions/", raw_in_use, "/raw"))
    version_intermediate_path <- path_resrepo(paste0(
      "versions/",
      intermediate_in_use, "/intermediate"
    ))
    raw_path <- path_resrepo("data/raw")
    intermediate_path <- path_resrepo("data/intermediate")
    # check that the links point to the correct directory
    if (!link_points_to(raw_path, version_raw_path)) {
      stop(
        "The link to the raw data is incorrect; run update_links() to ",
        "repair it (e.g. after moving the repository)"
      )
    }
    if (!link_points_to(intermediate_path, version_intermediate_path)) {
      stop(
        "The link to the intermediate data is incorrect; run update_links() ",
        "to repair it (e.g. after moving the repository)"
      )
    }
  }
  return(list(raw = raw_in_use, intermediate = intermediate_in_use))
}

#' Check whether a link points to a given directory
#'
#' Compares the directories that `link` and `target` resolve to, rather than
#' the text of the link: the links made in R are absolute, whereas those made
#' by the git hooks after a checkout or a merge are relative (e.g.
#' `../versions/starting/raw`), and `versions` may itself be a link to an
#' external directory.
#'
#' @param link the path of the link
#' @param target the path of the directory the link should point to
#' @returns TRUE if both paths exist and resolve to the same directory
#' @keywords internal
#' @noRd

link_points_to <- function(link, target) {
  # a missing link, a broken link or a missing target never match
  if (!dir.exists(link) || !dir.exists(target)) {
    return(FALSE)
  }
  # resolve all links in both paths, and compare the real directories
  # (on Windows, dir.exists() can return TRUE for a broken junction, for
  # which fs::path_real() errors)
  tryCatch(
    identical(
      as.character(fs::path_real(link)),
      as.character(fs::path_real(target))
    ),
    error = function(e) FALSE
  )
}
