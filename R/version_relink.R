#' Relink versions in a resrepo repository
#'
#' If a repository has been cloned, relinks the "versions" directory to the
#' "data" directory according to the version metadata. If a user wishes to move
#' the "versions" directory to a different location (or back to the root of the
#' repository), or repair missing or stale links, this function updates the
#' links and git hooks accordingly.
#'
#' Repositories versioned with older versions of resrepo ignore any file or
#' directory called `versions` (the line `versions` in `.gitignore`):
#' `version_relink()` replaces that line with `/versions`, which ignores only
#' the directory at the root, and commits `.gitignore` when on a branch and
#' that change can be committed on its own.
#'
#' The versions in use (in `data/version_meta/raw_in_use.meta` and
#' `intermediate_in_use.meta`) must be in the versions directory: if any is
#' missing (e.g. a mistyped `resources_path`, or data not yet copied there),
#' `version_relink()` stops, unless `create = TRUE`, which creates them empty.
#'
#' @param quiet If TRUE, the user will not be prompted to backup their data.
#'   Default is FALSE.
#' @param resources_path The path to a directory outside the repository that
#'   holds "versions", the directory containing versioned data (or to
#'   "versions" itself). If NULL (the default), "versions" is at the root of
#'   the repository.
#' @param create If TRUE, create the versions in use if they are missing
#'   (empty). Default is FALSE, which stops instead.
#' @returns TRUE if the relink was successful
#' @export


version_relink <- function(quiet = FALSE, resources_path = NULL,
                           create = FALSE) {
  # figure out if this repository already has data versioning

  if (!is.null(resources_path)) {
    # check that resources_path exists, and is outside the repository
    check_resources_path(resources_path)
  }
  if (!fs::file_exists(path_resrepo("data/version_meta/"))) {
    stop(
      "This resrepo repository has not been versioned. ",
      "All the data should be placed in the data folder. If you want ",
      "to version this repository, use version_setup()."
    )
  }
  relinked <- version_relink_impl(
    quiet = quiet, resources_path = resources_path, create = create
  )
  # older set-ups ignored any file or directory called versions: ignore only
  # the one at the root
  fix_versions_ignore(quiet = quiet)
  relinked
}

#' Ignore only the versions directory at the root of the repository
#'
#' Repositories versioned with resrepo up to 0.3.1 have the line `versions`
#' in `.gitignore`, which ignores any file or directory called `versions`
#' anywhere in the repository (e.g. `results/versions/`). This replaces it
#' with `/versions`, and commits `.gitignore` if nothing else was staged and
#' `.gitignore` had no other changes; otherwise it leaves the change for the
#' user to commit.
#'
#' @param quiet If TRUE, do not print messages
#' @returns TRUE if `.gitignore` was changed, invisibly
#' @keywords internal
#' @noRd

fix_versions_ignore <- function(quiet = FALSE) {
  gitignore <- path_resrepo(".gitignore")
  # nothing to do without a .gitignore, or without the old line
  if (!file.exists(gitignore)) {
    return(invisible(FALSE))
  }
  gitignore_lines <- readLines(gitignore)
  if (!"versions" %in% gitignore_lines) {
    return(invisible(FALSE))
  }
  # check that the commit would hold only this change: a git user identity is
  # configured, on a branch (not detached HEAD), nothing staged, and no other
  # change to .gitignore
  git_status <- git2r::status()
  has_signature <- !is.null(tryCatch(
    git2r::default_signature(),
    error = function(e) NULL
  ))
  can_commit <- has_signature &&
    !git2r::is_detached() &&
    length(git_status$staged) == 0 &&
    !".gitignore" %in% unlist(git_status$unstaged)
  # replace the line
  gitignore_lines[gitignore_lines == "versions"] <- "/versions"
  writeLines(gitignore_lines, gitignore)
  if (can_commit) {
    # relative to the repository root, so paths with regex metacharacters work
    git2r::add(path = ".gitignore")
    git2r::commit(message = "Ignore only the versions directory at the root")
    if (!quiet) {
      message(
        "'versions' in .gitignore was replaced with '/versions' (only the ",
        "directory at the root is ignored), and committed"
      )
    }
  } else {
    message(
      "'versions' in .gitignore was replaced with '/versions' (only the ",
      "directory at the root is ignored); please commit .gitignore"
    )
  }
  invisible(TRUE)
}


#' Relink versions and data links in a versioned repository
#'
#' Validates `versions_path` and existing `data/raw` and `data/intermediate`
#' directories before touching any link (so a failure never leaves a stale
#' `/versions` link behind), then updates `/versions` (when `resources_path`
#' is given), recreates `data/raw` and `data/intermediate` links (replacing
#' missing, dangling, stale or absolute links), and installs the git hooks.
#'
#' @param quiet If TRUE, suppress messages.
#' @param resources_path The path to the directory that holds "versions", the
#'   directory containing versioned data (or to "versions" itself). If NULL
#'   (the default), "versions" is at the root of the repository.
#' @param create If TRUE, create the versions directory and the versions in
#'   use if they are missing (empty); if FALSE, stop instead.
#' @returns TRUE if the relink was successful
#' @keywords internal
#' @noRd

version_relink_impl <- function(quiet = FALSE, resources_path = NULL,
                                create = FALSE) {
  # verify that no non-link target path is a regular file or a non-empty real
  # directory BEFORE creating or modifying anything, so a failure never leaves
  # a partial relink or empty directories in resources_path
  check_dirs <- c(
    if (!is.null(resources_path)) path_resrepo("versions"),
    path_resrepo("data/raw"),
    path_resrepo("data/intermediate")
  )
  for (check_dir in check_dirs) {
    if (!fs::is_link(check_dir) && file.exists(check_dir) &&
      !dir.exists(check_dir)) { # nolint
      stop(
        "the path ", check_dir, " is a file, not a directory or link; ",
        "remove or move it before relinking"
      )
    }
    if (!fs::is_link(check_dir) && dir.exists(check_dir) &&
      length(list.files(check_dir, all.files = TRUE, no.. = TRUE)) != 0) { # nolint
      stop(
        "the data_dir ", check_dir, " already exists and is not empty!\n",
        "Before creating a link, move all files to the target_dir first."
      )
    }
  }

  # find the versions directory: versions/ at the root of the repository, or
  # <resources_path>/versions (resources_path itself if called versions)
  if (is.null(resources_path)) {
    versions_path <- path_resrepo("versions")
    # check target via path_real(): on Windows, dir.exists() can return TRUE
    # for a broken junction whose target was deleted
    link_broken <- fs::is_link(versions_path) && !tryCatch(
      dir.exists(fs::path_real(versions_path)),
      error = function(e) FALSE
    )
    if (link_broken) {
      stop(
        "The link ", versions_path, " is broken; supply resources_path ",
        "or remove the broken link before relinking."
      )
    }
  } else {
    versions_path <- resources_versions_path(resources_path)
  }
  # without data, stop unless asked to start with empty versions (this used
  # to create them silently, e.g. when resources_path was mistyped)
  if (!dir.exists(versions_path)) {
    if (!create) {
      stop(
        "There are no versions in ", versions_path, ". Give resources_path, ",
        "the directory that holds 'versions', or use create = TRUE to ",
        "start with empty versions."
      )
    }
    dir.create(versions_path, recursive = TRUE)
  }
  # the versions in use must be there (or be created if create = TRUE)
  check_versions_in_use(versions_path, create = create)

  # link versions/ to the external versions directory (replacing any existing
  # or dangling link)
  if (!is.null(resources_path)) {
    versions_link <- path_resrepo("versions")
    if (fs::is_link(versions_link)) {
      fs::link_delete(versions_link)
    }
    data_dir_link(
      link_dir = "/versions",
      target_dir = versions_path
    )
  }

  # update links for 'data/raw' and 'data/intermediate' to the versions in use
  # (replacing any existing, stale, old-absolute or dangling link)
  raw_in_use <- readLines(con = path_resrepo(
    "data/version_meta/raw_in_use.meta"
  ))
  intermediate_in_use <- readLines(con = path_resrepo(
    "data/version_meta/intermediate_in_use.meta"
  ))
  raw_link <- path_resrepo("data/raw")
  intermediate_link <- path_resrepo("data/intermediate")
  if (fs::is_link(raw_link)) {
    fs::link_delete(raw_link)
  }
  if (fs::is_link(intermediate_link)) {
    fs::link_delete(intermediate_link)
  }
  data_dir_link(
    target_dir = path_resrepo(paste0("versions/", raw_in_use, "/raw")),
    link_dir = "data/raw"
  )
  data_dir_link(
    target_dir = path_resrepo(paste0(
      "versions/", intermediate_in_use,
      "/intermediate"
    )),
    link_dir = "data/intermediate"
  )
  # ensure git hooks are installed and up to date
  add_git_hooks()
  return(TRUE)
}

#' Check that the versions in use are in a versions directory
#'
#' Reads the versions in use from `data/version_meta/raw_in_use.meta` and
#' `intermediate_in_use.meta`, and checks that `<versions_path>/<raw>/raw`
#' and `<versions_path>/<intermediate>/intermediate` exist. Missing ones are
#' created (empty) if `create` is TRUE; otherwise this stops, naming them.
#'
#' @param versions_path the versions directory
#' @param create whether to create missing versions
#' @returns TRUE, or an error
#' @keywords internal
#' @noRd

check_versions_in_use <- function(versions_path, create = FALSE) {
  raw_in_use <- readLines(path_resrepo("data/version_meta/raw_in_use.meta"))
  intermediate_in_use <- readLines(path_resrepo(
    "data/version_meta/intermediate_in_use.meta"
  ))
  needed <- c(
    file.path(versions_path, raw_in_use, "raw"),
    file.path(versions_path, intermediate_in_use, "intermediate")
  )
  missing_versions <- needed[!dir.exists(needed)]
  if (length(missing_versions) > 0) {
    if (!create) {
      stop(
        "The versions in use are missing: ",
        paste(missing_versions, collapse = ", "),
        ". Check resources_path, or use create = TRUE to create them empty."
      )
    }
    fs::dir_create(missing_versions)
  }
  TRUE
}
