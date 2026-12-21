#' Update links to the data directories
#'
#' Update links to the data directories, so that they point to the correct
#' version in the `versions` directory. If they links do not exist,
#' they will be created. If they exist, they will be updated only if the target
#' directory has changed.
#'
#' @param quiet if TRUE, do not print messages
#' @returns TRUE if successful
#' @export

update_links <- function(quiet = FALSE) {
  # get the current version
  in_use <- get_versions_in_use(check_links = FALSE)
  # check that the raw version exists
  if (!dir.exists(path_resrepo(paste0("versions/", in_use$raw, "/raw")))) {
    stop("the version ", in_use$raw, " does not exist!")
  }
  # and now do the same for intermediate
  if (!dir.exists(path_resrepo(paste0(
    "versions/", in_use$intermediate,
    "/intermediate"
  )))) {
    stop("the version ", in_use$intermediate, " does not exist!")
  }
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
  version_raw_path <- path_resrepo(paste0("versions/", in_use$raw, "/raw"))
  version_intermediate_path <- path_resrepo(paste0(
    "versions/",
    in_use$intermediate, "/intermediate"
  ))
  raw_path <- path_resrepo("data/raw")
  intermediate_path <- path_resrepo("data/intermediate")
  # if the link exists but points to the wrong directory, delete
  # the link (compare the directories they resolve to, as the links made
  # by the git hooks are relative)
  if (fs::is_link(raw_path) &&
    !link_points_to(raw_path, version_raw_path)) { # nolint
    fs::link_delete(raw_path)
  }
  if (fs::is_link(intermediate_path) &&
    !link_points_to(intermediate_path, version_intermediate_path)) { # nolint
    fs::link_delete(intermediate_path)
  }
  # record whether any link is (re)created, to report it once at the end
  links_created <- FALSE
  # if the link does not exist, create it
  if (!fs::is_link(raw_path)) {
    fs::link_create(
      link_target(version_raw_path, raw_path), raw_path,
      symbolic = TRUE
    )
    links_created <- TRUE
  }
  if (!fs::is_link(intermediate_path)) {
    fs::link_create(
      link_target(version_intermediate_path, intermediate_path),
      intermediate_path,
      symbolic = TRUE
    )
    links_created <- TRUE
  }
  # report the update whichever link was made
  if (links_created && !quiet) {
    message("Links updated")
  }

  return(invisible(TRUE))
}
