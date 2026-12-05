#' Initialise a resrepo
#'
#' Initialise a resrepo, creating all the necessary files and directories.
#'
#' In a repository that already has files, nothing is overwritten: the
#' files of the template that exist already (e.g. `README.md`) are kept (and
#' listed in a message), and the rules of the template's `.gitignore` that
#' are missing are appended to the existing `.gitignore`. Only the files
#' that `init_resrepo()` created or changed are committed, so that other
#' files (data, secrets, work in progress) are left as they were; a
#' `.gitignore` that had uncommitted changes is left for the user to commit.
#' Calling `init_resrepo()` on a repository that is already versioned (has
#' `data/version_meta/`) stops with an error, to avoid creating real `data/raw`
#' and `data/intermediate` directories on a fresh clone before
#' [version_relink()].
#'
#' @param path the path of the git repository to initialise (or of a
#'   directory inside it); by default, the working directory
#' @returns TRUE if all the files of the template were created or kept
#'
#' @export

init_resrepo <- function(path = ".") {
  if (!dir.exists(path)) {
    stop("The path ", path, " does not exist!")
  }
  # work in the repository at path (it used to be ignored, and the
  # repository of the working directory initialised instead), and return to
  # the working directory at the end
  old_wd <- setwd(path)
  on.exit(setwd(old_wd), add = TRUE)
  git_root <- find_git_root()
  # do not run on a repository that is already versioned: on a fresh clone
  # this would create real data/raw and data/intermediate directories and
  # break version_relink()
  if (fs::file_exists(path_resrepo("data/version_meta/"))) {
    stop(
      "This repository is already versioned; if you cloned it, use ",
      "version_relink() to link your data"
    )
  }
  # the commit must hold only what init_resrepo() creates: stop if other
  # changes are staged already
  if (length(git2r::status(untracked = FALSE)$staged) > 0) {
    stop(
      "There are staged changes in this repository; please commit or ",
      "unstage them before initialising the resrepo"
    )
  }
  # uncommitted changes to .gitignore are the user's: .gitignore is then
  # left for the user to commit
  gitignore_changed <- ".gitignore" %in%
    unlist(git2r::status(untracked = FALSE)$unstaged)
  template_dir <- system.file("template", package = "resrepo")
  # the files of the template, and where they go in the repository (the
  # template holds "gitignore", which becomes ".gitignore")
  template_files <- list.files(template_dir, recursive = TRUE, all.files = TRUE)
  repo_files <- ifelse(template_files == "gitignore", ".gitignore",
    template_files
  )
  # the files created or changed (to commit), and those kept as they were
  changed_files <- character(0)
  kept_files <- character(0)
  copy_results <- logical(0)
  for (i in seq_along(template_files)) {
    template_file <- file.path(template_dir, template_files[i])
    repo_file <- file.path(git_root, repo_files[i])
    if (repo_files[i] == ".gitignore" && file.exists(repo_file)) {
      # add the rules of the template that are missing from the existing
      # .gitignore (blank lines and comments are not rules)
      template_lines <- readLines(template_file)
      existing_lines <- readLines(repo_file, warn = FALSE)
      is_rule <- nzchar(trimws(template_lines)) &
        !startsWith(trimws(template_lines), "#")
      missing_rules <- template_lines[is_rule &
        !template_lines %in% existing_lines] # nolint
      if (length(missing_rules) > 0) {
        writeLines(
          c(existing_lines, "", "## added by resrepo", missing_rules),
          repo_file
        )
        if (gitignore_changed) {
          message(
            "The rules of resrepo were added to .gitignore, which had ",
            "uncommitted changes: please commit it"
          )
        } else {
          changed_files <- c(changed_files, repo_files[i])
        }
      }
      copy_results <- c(copy_results, TRUE)
    } else if (file.exists(repo_file)) {
      # keep the existing file
      kept_files <- c(kept_files, repo_files[i])
      copy_results <- c(copy_results, TRUE)
    } else {
      # copy the file of the template
      dir.create(dirname(repo_file), recursive = TRUE, showWarnings = FALSE)
      copy_results <- c(copy_results, file.copy(template_file, repo_file))
      changed_files <- c(changed_files, repo_files[i])
    }
  }
  if (length(kept_files) > 0) {
    message(
      "These files exist already, and were kept: ",
      paste(kept_files, collapse = ", ")
    )
  }
  # create hidden file with resrepo version
  # TODO add a line saying not to delete this file
  writeLines(
    text = as.character(utils::packageVersion("resrepo")),
    con = path_resrepo(".resrepo_version")
  )
  changed_files <- c(changed_files, ".resrepo_version")
  dir.create(path_resrepo("/data/raw/original"), showWarnings = FALSE)
  if (all(copy_results)) {
    # commit initial repository, with only the files created or changed
    # (without any commits version_setup will give an error); pass paths
    # relative to the repository root, as git2r::add() strips the workdir
    # prefix from absolute paths with an unescaped regular expression
    git2r::add(path = changed_files)
    # commit, unless there is nothing new (e.g. a second call)
    if (length(git2r::status(untracked = FALSE)$staged) > 0) {
      git2r::commit(message = "Initialise resrepo")
    }
    return(TRUE)
  } else {
    warning("something went wrong; not all files were included in the template")
    return(FALSE)
  }
}
