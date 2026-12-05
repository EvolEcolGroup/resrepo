#' Diagnose data versioning problems in a resrepo repository
#'
#' Checks the state of data versioning in the current `resrepo` repository
#' without modifying any files, links, or git hooks. Reports any problems found
#' and suggests how to repair them (typically with [version_relink()] or
#' [update_links()]).
#'
#' @details
#' `version_doctor()` runs read-only checks on:
#' - `version_meta`: presence and validity of `data/version_meta/`,
#'   `raw_in_use.meta`, `intermediate_in_use.meta`, and the metadata files for
#'   the versions in use.
#' - `versions_dir`: whether `versions/` exists and is a valid directory or
#'   link (not missing, broken, or a regular file).
#' - `versions_in_use`: whether `versions/<raw>/raw` and
#'   `versions/<intermediate>/intermediate` exist.
#' - `data_raw_link` and `data_intermediate_link`: whether `data/raw` and
#'   `data/intermediate` are valid links pointing to the versions in use (not
#'   missing, broken, stale, regular files, or real directories).
#' - `gitignore`: whether `.gitignore` ignores `/versions` (warning on legacy
#'   unanchored `versions`), `data/raw`, and `data/intermediate`.
#' - `git_hooks`: whether all four `resrepo` git hooks (`post-checkout`,
#'   `post-merge`, `post-commit`, `post-rewrite`) are installed, executable
#'   (on Unix), and up to date.
#'
#' @param quiet Logical. If `TRUE`, suppress the diagnostic summary printed via
#'   `message()`. Default is `FALSE`.
#' @returns Invisibly, a `data.frame` with one row per check and columns
#'   `check` (character), `status` (`"ok"`, `"warning"`, or `"error"`),
#'   `detail` (character), and `fix` (character; `""` when `status == "ok"`).
#' @seealso [version_relink()], [update_links()], [get_versions_in_use()]
#' @examples
#' \dontrun{
#' version_doctor()
#' report <- version_doctor(quiet = TRUE)
#' }
#' @export

version_doctor <- function(quiet = FALSE) {
  # ensure we are inside a valid git repository (consistent with other resrepo
  # versioning functions)
  find_git_root()

  # if the repository has not been versioned, report that and stop checking
  if (!dir.exists(path_resrepo("data/version_meta"))) {
    report <- doctor_row(
      check = "version_meta",
      status = "error",
      detail = "data/version_meta/ does not exist; repository is not versioned",
      fix = "Run version_setup() to enable data versioning"
    )
    if (!quiet) {
      print_doctor_report(report)
    }
    return(invisible(report))
  }

  # 1. check metadata files and read the versions in use
  meta_res <- doctor_check_meta()
  # 2. check the versions/ directory or external link
  versions_res <- doctor_check_versions_dir()
  # 3. check that the in-use version folders exist inside versions/
  in_use_res <- doctor_check_versions_in_use(
    raw_ver = meta_res$raw,
    int_ver = meta_res$intermediate,
    versions_ok = versions_res$row$status == "ok"
  )
  # 4 & 5. check the data/raw and data/intermediate links
  raw_link_res <- doctor_check_data_link(
    kind = "raw",
    ver = meta_res$raw,
    target_ok = in_use_res$raw_ok
  )
  int_link_res <- doctor_check_data_link(
    kind = "intermediate",
    ver = meta_res$intermediate,
    target_ok = in_use_res$int_ok
  )
  # 6. check .gitignore entries
  gitignore_row <- doctor_check_gitignore()
  # 7. check git hooks
  hooks_row <- doctor_check_hooks()

  report <- rbind(
    meta_res$row,
    versions_res$row,
    in_use_res$row,
    raw_link_res,
    int_link_res,
    gitignore_row,
    hooks_row
  )
  rownames(report) <- NULL

  if (!quiet) {
    print_doctor_report(report)
  }
  invisible(report)
}

#' Build a single row of a version_doctor() report
#'
#' @param check Name of the diagnostic check
#' @param status One of `"ok"`, `"warning"`, or `"error"`
#' @param detail Human-readable description of the finding
#' @param fix Suggested fix (empty string when `status == "ok"`)
#' @returns A 1-row `data.frame`
#' @keywords internal
#' @noRd

doctor_row <- function(check, status, detail, fix = "") {
  data.frame(
    check = check,
    status = status,
    detail = detail,
    fix = fix,
    stringsAsFactors = FALSE
  )
}

#' Check whether a link target resolves to an existing directory
#'
#' Safe on Windows where `dir.exists()` can return `TRUE` for a broken
#' junction whose target was removed.
#'
#' @param path Path to a symbolic link or junction
#' @returns Logical
#' @keywords internal
#' @noRd

doctor_link_valid <- function(path) {
  tryCatch(
    dir.exists(fs::path_real(path)),
    error = function(e) FALSE
  )
}

#' Check data/version_meta/ files
#'
#' @returns A list with `row`, `raw`, and `intermediate`
#' @keywords internal
#' @noRd

doctor_check_meta <- function() {
  raw_meta <- path_resrepo("data/version_meta/raw_in_use.meta")
  int_meta <- path_resrepo("data/version_meta/intermediate_in_use.meta")

  read_ver <- function(p) {
    if (!file.exists(p)) {
      return(NULL)
    }
    lines <- trimws(readLines(p, warn = FALSE))
    lines <- lines[nzchar(lines)]
    if (length(lines) != 1) {
      return(NA_character_)
    }
    lines
  }

  raw_ver <- read_ver(raw_meta)
  int_ver <- read_ver(int_meta)

  problems <- character(0)
  if (is.null(raw_ver)) {
    problems <- c(problems, "data/version_meta/raw_in_use.meta is missing")
  } else if (is.na(raw_ver)) {
    problems <- c(
      problems,
      "data/version_meta/raw_in_use.meta must contain a single version name"
    )
  }
  if (is.null(int_ver)) {
    problems <- c(
      problems, "data/version_meta/intermediate_in_use.meta is missing"
    )
  } else if (is.na(int_ver)) {
    problems <- c(
      problems,
      paste0(
        "data/version_meta/intermediate_in_use.meta ",
        "must contain a single version name"
      )
    )
  }

  if (length(problems) > 0) {
    return(list(
      row = doctor_row(
        check = "version_meta",
        status = "error",
        detail = paste(problems, collapse = "; "),
        fix = paste0(
          "Restore the missing or malformed file(s) from git ",
          "(e.g. git checkout -- data/version_meta)"
        )
      ),
      raw = if (!is.null(raw_ver) && !is.na(raw_ver)) raw_ver else NULL,
      intermediate = if (!is.null(int_ver) && !is.na(int_ver)) int_ver else NULL
    ))
  }

  # check that the per-version .meta files exist for the versions in use
  expected_meta <- unique(c(
    paste0("data/version_meta/", raw_ver, ".meta"),
    paste0("data/version_meta/", int_ver, ".meta")
  ))
  missing_meta <- expected_meta[!file.exists(path_resrepo(expected_meta))]
  if (length(missing_meta) > 0) {
    return(list(
      row = doctor_row(
        check = "version_meta",
        status = "warning",
        detail = paste0(
          "Missing metadata file(s): ", paste(missing_meta, collapse = ", ")
        ),
        fix = "Check git history for the missing .meta file(s)"
      ),
      raw = raw_ver,
      intermediate = int_ver
    ))
  }

  list(
    row = doctor_row(
      check = "version_meta",
      status = "ok",
      detail = paste0("raw: '", raw_ver, "', intermediate: '", int_ver, "'")
    ),
    raw = raw_ver,
    intermediate = int_ver
  )
}

#' Check the versions/ directory or external link
#'
#' @returns A list with `row`
#' @keywords internal
#' @noRd

doctor_check_versions_dir <- function() {
  vpath <- path_resrepo("versions")
  if (fs::is_link(vpath)) {
    if (!doctor_link_valid(vpath)) {
      return(list(row = doctor_row(
        check = "versions_dir",
        status = "error",
        detail = "The link 'versions' is broken (target does not exist)",
        fix = paste0(
          "Run version_relink(resources_path = <path>) with the new location, ",
          "or remove the broken link"
        )
      )))
    }
    real_target <- as.character(fs::path_real(vpath))
    return(list(row = doctor_row(
      check = "versions_dir",
      status = "ok",
      detail = paste0("Linked to ", real_target)
    )))
  }
  if (file.exists(vpath) && !dir.exists(vpath)) {
    return(list(row = doctor_row(
      check = "versions_dir",
      status = "error",
      detail = "'versions' is a regular file, not a directory or link",
      fix = "Remove or move 'versions' and run version_relink()"
    )))
  }
  if (!dir.exists(vpath)) {
    return(list(row = doctor_row(
      check = "versions_dir",
      status = "error",
      detail = "'versions/' directory does not exist",
      fix = paste0(
        "Run version_relink(resources_path = <path>) if versions are stored ",
        "externally, or version_relink(create = TRUE) to create empty versions"
      )
    )))
  }
  list(row = doctor_row(
    check = "versions_dir",
    status = "ok",
    detail = "Local directory at versions/"
  ))
}

#' Check that the in-use raw and intermediate version directories exist
#'
#' @param raw_ver Name of the raw version in use, or `NULL`
#' @param int_ver Name of the intermediate version in use, or `NULL`
#' @param versions_ok Logical; whether `versions/` itself is valid
#' @returns A list with `row`, `raw_ok`, and `int_ok`
#' @keywords internal
#' @noRd

doctor_check_versions_in_use <- function(raw_ver, int_ver, versions_ok) {
  if (!versions_ok || is.null(raw_ver) || is.null(int_ver)) {
    return(list(
      row = doctor_row(
        check = "versions_in_use",
        status = "error",
        detail = paste0(
          "Cannot verify in-use version directories until version_meta and ",
          "versions_dir are fixed"
        ),
        fix = paste0(
          "Fix version_meta and versions_dir first, ",
          "then run version_relink()"
        )
      ),
      raw_ok = FALSE,
      int_ok = FALSE
    ))
  }

  raw_rel <- paste0("versions/", raw_ver, "/raw")
  int_rel <- paste0("versions/", int_ver, "/intermediate")
  raw_ok <- dir.exists(path_resrepo(raw_rel))
  int_ok <- dir.exists(path_resrepo(int_rel))

  missing_dirs <- c(
    if (!raw_ok) raw_rel,
    if (!int_ok) int_rel
  )
  if (length(missing_dirs) > 0) {
    return(list(
      row = doctor_row(
        check = "versions_in_use",
        status = "error",
        detail = paste0(
          "Missing version folder(s): ", paste(missing_dirs, collapse = ", ")
        ),
        fix = paste0(
          "Copy or download the missing version(s) into 'versions/', run ",
          "version_relink(resources_path = <path>), or ",
          "version_relink(create = TRUE) to create them empty"
        )
      ),
      raw_ok = raw_ok,
      int_ok = int_ok
    ))
  }

  list(
    row = doctor_row(
      check = "versions_in_use",
      status = "ok",
      detail = paste0("Both '", raw_rel, "' and '", int_rel, "' exist")
    ),
    raw_ok = TRUE,
    int_ok = TRUE
  )
}

#' Check a single data directory link (data/raw or data/intermediate)
#'
#' @param kind Either `"raw"` or `"intermediate"`
#' @param ver Version name in use, or `NULL`
#' @param target_ok Logical; whether the expected version folder exists
#' @returns A 1-row `data.frame`
#' @keywords internal
#' @noRd

doctor_check_data_link <- function(kind, ver, target_ok) {
  check_name <- paste0("data_", kind, "_link")
  rel_path <- paste0("data/", kind)
  full_path <- path_resrepo(rel_path)

  # regular file in place of link
  if (!fs::is_link(full_path) && file.exists(full_path) &&
    !dir.exists(full_path)) { # nolint
    return(doctor_row(
      check = check_name,
      status = "error",
      detail = paste0("'", rel_path, "' is a regular file, not a link"),
      fix = paste0("Remove or move '", rel_path, "' and run version_relink()")
    ))
  }

  # real directory in place of link
  if (!fs::is_link(full_path) && dir.exists(full_path)) {
    n_entries <- length(list.files(full_path, all.files = TRUE, no.. = TRUE))
    if (n_entries == 0) {
      return(doctor_row(
        check = check_name,
        status = "error",
        detail = paste0(
          "'", rel_path, "' is an empty directory instead of a link"
        ),
        fix = "Run version_relink() to replace it with a link"
      ))
    }
    target_hint <- if (!is.null(ver)) {
      paste0("versions/", ver, "/", kind)
    } else {
      paste0("versions/<version>/", kind)
    }
    return(doctor_row(
      check = check_name,
      status = "error",
      detail = paste0(
        "'", rel_path, "' is a non-empty directory instead of a link"
      ),
      fix = paste0(
        "Move files from '", rel_path, "' into '", target_hint,
        "' first, then run version_relink()"
      )
    ))
  }

  # missing link
  if (!fs::is_link(full_path)) {
    return(doctor_row(
      check = check_name,
      status = "error",
      detail = paste0("Link '", rel_path, "' is missing"),
      fix = "Run update_links() or version_relink()"
    ))
  }

  # broken link or junction
  if (!doctor_link_valid(full_path)) {
    return(doctor_row(
      check = check_name,
      status = "error",
      detail = paste0("Link '", rel_path, "' is broken"),
      fix = "Run update_links() or version_relink()"
    ))
  }

  # cannot compare targets if the expected version directory is missing
  if (!target_ok || is.null(ver)) {
    return(doctor_row(
      check = check_name,
      status = "error",
      detail = paste0(
        "Link '", rel_path, "' cannot be verified because the target version ",
        "is missing"
      ),
      fix = "Fix versions_in_use first, then run version_relink()"
    ))
  }

  expected_rel <- paste0("versions/", ver, "/", kind)
  expected_full <- path_resrepo(expected_rel)
  if (!link_points_to(full_path, expected_full)) {
    current_target <- as.character(fs::link_path(full_path))
    return(doctor_row(
      check = check_name,
      status = "error",
      detail = paste0(
        "Link '", rel_path, "' points to '", current_target,
        "' instead of '", expected_rel, "'"
      ),
      fix = "Run update_links() or version_relink()"
    ))
  }

  doctor_row(
    check = check_name,
    status = "ok",
    detail = paste0("Linked to ", expected_rel)
  )
}

#' Check .gitignore entries for versioned data
#'
#' @returns A 1-row `data.frame`
#' @keywords internal
#' @noRd

doctor_check_gitignore <- function() {
  gi_path <- path_resrepo(".gitignore")
  if (!file.exists(gi_path)) {
    return(doctor_row(
      check = "gitignore",
      status = "error",
      detail = "'.gitignore' is missing",
      fix = paste0(
        "Create '.gitignore' with '/versions', 'data/raw', and ",
        "'data/intermediate'"
      )
    ))
  }

  lines <- trimws(readLines(gi_path, warn = FALSE))
  has_legacy_versions <- "versions" %in% lines
  has_root_versions <- any(lines %in% c("/versions", "/versions/"))
  has_raw <- any(lines %in% c(
    "data/raw", "/data/raw", "data/raw/", "/data/raw/"
  ))
  has_int <- any(lines %in% c(
    "data/intermediate", "/data/intermediate",
    "data/intermediate/", "/data/intermediate/"
  ))

  missing_entries <- c(
    if (!has_root_versions && !has_legacy_versions) "/versions",
    if (!has_raw) "data/raw",
    if (!has_int) "data/intermediate"
  )

  if (length(missing_entries) > 0) {
    detail <- paste0(
      "'.gitignore' is missing: ", paste(missing_entries, collapse = ", ")
    )
    if (has_legacy_versions) {
      detail <- paste0(
        detail, "; also uses legacy 'versions' instead of '/versions'"
      )
    }
    return(doctor_row(
      check = "gitignore",
      status = "error",
      detail = detail,
      fix = paste0(
        "Add ", paste(missing_entries, collapse = ", "),
        " to '.gitignore' (and run version_relink() if needed)"
      )
    ))
  }

  if (has_legacy_versions && !has_root_versions) {
    return(doctor_row(
      check = "gitignore",
      status = "warning",
      detail = paste0(
        "'.gitignore' contains 'versions' instead of '/versions' ",
        "(ignores any directory named 'versions')"
      ),
      fix = "Run version_relink() to replace 'versions' with '/versions'"
    ))
  }

  doctor_row(
    check = "gitignore",
    status = "ok",
    detail = paste0(
      "'.gitignore' ignores '/versions', 'data/raw', and 'data/intermediate'"
    )
  )
}

#' Check that all four resrepo git hooks are installed, executable and current
#'
#' @returns A 1-row `data.frame`
#' @keywords internal
#' @noRd

doctor_check_hooks <- function() {
  hooks_dir <- git_hooks_dir()
  expected_hooks <- c(
    "post-checkout", "post-merge", "post-commit", "post-rewrite"
  )

  missing_hooks <- character(0)
  foreign_hooks <- character(0)
  not_exec_hooks <- character(0)
  outdated_hooks <- character(0)

  for (hook in expected_hooks) {
    hook_path <- file.path(hooks_dir, hook)
    if (!file.exists(hook_path)) {
      missing_hooks <- c(missing_hooks, hook)
      next
    }
    if (!is_resrepo_hook(hook_path)) {
      foreign_hooks <- c(foreign_hooks, hook)
      next
    }
    if (.Platform$OS.type != "windows" &&
      file.access(hook_path, mode = 1) != 0) { # nolint
      not_exec_hooks <- c(not_exec_hooks, hook)
    }
    pkg_hook <- system.file("githooks", hook, package = "resrepo")
    if (nzchar(pkg_hook) &&
      !identical(
        readLines(hook_path, warn = FALSE),
        readLines(pkg_hook, warn = FALSE)
      )) { # nolint
      outdated_hooks <- c(outdated_hooks, hook)
    }
  }

  err_parts <- c(
    if (length(missing_hooks) > 0) {
      paste0("missing: ", paste(missing_hooks, collapse = ", "))
    },
    if (length(foreign_hooks) > 0) {
      paste0("not resrepo's: ", paste(foreign_hooks, collapse = ", "))
    },
    if (length(not_exec_hooks) > 0) {
      paste0("not executable: ", paste(not_exec_hooks, collapse = ", "))
    }
  )

  if (length(err_parts) > 0) {
    return(doctor_row(
      check = "git_hooks",
      status = "error",
      detail = paste0(
        "Git hooks issue (", paste(err_parts, collapse = "; "), ")"
      ),
      fix = "Run version_relink() to install or repair git hooks"
    ))
  }

  if (length(outdated_hooks) > 0) {
    return(doctor_row(
      check = "git_hooks",
      status = "warning",
      detail = paste0(
        "Outdated resrepo hook(s): ", paste(outdated_hooks, collapse = ", ")
      ),
      fix = "Run version_relink() to update git hooks"
    ))
  }

  doctor_row(
    check = "git_hooks",
    status = "ok",
    detail = "All 4 git hooks are installed and up to date"
  )
}

#' Print a version_doctor() report via message()
#'
#' @param report A `data.frame` returned by `version_doctor()`
#' @returns NULL, invisibly
#' @keywords internal
#' @noRd

print_doctor_report <- function(report) {
  tags <- c(ok = "[OK]   ", warning = "[WARN] ", error = "[ERROR]")
  lines <- character(0)
  for (i in seq_len(nrow(report))) {
    tag <- tags[[report$status[i]]]
    lines <- c(
      lines,
      paste0(tag, " ", report$check[i], ": ", report$detail[i])
    )
    if (nzchar(report$fix[i])) {
      lines <- c(lines, paste0("        Fix: ", report$fix[i]))
    }
  }

  n_err <- sum(report$status == "error")
  n_warn <- sum(report$status == "warning")
  if (n_err == 0 && n_warn == 0) {
    summary_line <- "All versioning checks passed."
  } else {
    summary_line <- paste0(
      "Found ", n_err, " error(s) and ", n_warn, " warning(s)."
    )
  }
  message(paste(c(lines, summary_line), collapse = "\n"))
  invisible(NULL)
}
