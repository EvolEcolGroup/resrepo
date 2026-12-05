test_that("version_doctor reports healthy local and external versioned repos", {
  base_dir <- file.path(tempdir(), "resrepo_doctor_healthy")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  dir.create(base_dir)
  withr::defer(fs::dir_delete(base_dir))

  # 1. unversioned repo reports not versioned and suggests version_setup()
  unver_dir <- file.path(base_dir, "unversioned")
  dir.create(unver_dir)
  r0 <- git2r::init(unver_dir, branch = "main")
  git2r::config(r0, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(unver_dir, {
    init_resrepo()
    rep0 <- NULL
    expect_message(
      rep0 <- version_doctor(),
      "not versioned"
    )
    expect_identical(nrow(rep0), 1L)
    expect_identical(rep0$check, "version_meta")
    expect_identical(rep0$status, "error")
    expect_match(rep0$fix, "version_setup")
  })

  # 2. healthy local versioned repo passes all 7 checks
  local_dir <- file.path(base_dir, "local_repo")
  dir.create(local_dir)
  r1 <- git2r::init(local_dir, branch = "main")
  git2r::config(r1, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(local_dir, {
    init_resrepo()
    expect_true(version_setup(quiet = TRUE))
    expect_message(
      rep1 <- version_doctor(),
      "All versioning checks passed"
    )
    expect_no_message(rep1_q <- version_doctor(quiet = TRUE))
    expect_identical(rep1, rep1_q)
    expect_identical(nrow(rep1), 7L)
    expect_true(all(rep1$status == "ok"))
    expect_true(all(rep1$fix == ""))
    expect_true(git_is_clean())
  })

  # 3. healthy repo with external resources_path passes all 7 checks
  ext_dir <- file.path(base_dir, "ext_repo")
  ext_storage <- file.path(base_dir, "ext_storage")
  dir.create(ext_dir)
  dir.create(ext_storage)
  r2 <- git2r::init(ext_dir, branch = "main")
  git2r::config(r2, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(ext_dir, {
    init_resrepo()
    expect_true(version_setup(resources_path = ext_storage, quiet = TRUE))
    rep2 <- version_doctor(quiet = TRUE)
    expect_true(all(rep2$status == "ok"))
    v_row <- rep2[rep2$check == "versions_dir", ]
    expect_match(v_row$detail, "^Linked to ")
  })
})

test_that("version_doctor diagnoses broken, missing and wrong data links", {
  base_dir <- file.path(tempdir(), "resrepo_doctor_links")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  dir.create(base_dir)
  withr::defer(fs::dir_delete(base_dir))

  r <- git2r::init(base_dir, branch = "main")
  git2r::config(r, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(base_dir, {
    init_resrepo()
    expect_true(version_setup(quiet = TRUE))

    # manually deleted data/raw link: doctor diagnoses without fixing
    fs::link_delete(path_resrepo("data/raw"))
    rep <- version_doctor(quiet = TRUE)
    raw_row <- rep[rep$check == "data_raw_link", ]
    expect_identical(raw_row$status, "error")
    expect_match(raw_row$detail, "missing")
    expect_match(raw_row$fix, "version_relink")
    # read-only: link is still missing until version_relink() runs
    expect_false(fs::is_link(path_resrepo("data/raw")))

    # version_relink() repairs it and doctor reports all ok
    expect_true(version_relink(quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # stale link pointing to the wrong version folder
    expect_true(version_add(
      intermediate_new_version = "v2",
      intermediate_description = "v2",
      push = FALSE, quiet = TRUE
    ))
    fs::link_delete(path_resrepo("data/intermediate"))
    fs::link_create(
      path_resrepo("versions/initial/intermediate"),
      path_resrepo("data/intermediate")
    )
    rep_stale <- version_doctor(quiet = TRUE)
    int_row <- rep_stale[rep_stale$check == "data_intermediate_link", ]
    expect_identical(int_row$status, "error")
    expect_match(int_row$detail, "points to")
    expect_true(version_relink(quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # empty real directory vs non-empty real directory vs regular file
    fs::link_delete(path_resrepo("data/raw"))
    dir.create(path_resrepo("data/raw"))
    rep_empty <- version_doctor(quiet = TRUE)
    expect_match(
      rep_empty$detail[rep_empty$check == "data_raw_link"],
      "empty directory"
    )
    expect_true(version_relink(quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    fs::link_delete(path_resrepo("data/raw"))
    dir.create(path_resrepo("data/raw"))
    writeLines("important", path_resrepo("data/raw/keep.txt"))
    rep_nonempty <- version_doctor(quiet = TRUE)
    expect_match(
      rep_nonempty$detail[rep_nonempty$check == "data_raw_link"],
      "non-empty directory"
    )
    expect_match(
      rep_nonempty$fix[rep_nonempty$check == "data_raw_link"],
      "Move files"
    )
    fs::dir_delete(path_resrepo("data/raw"))

    writeLines("oops", path_resrepo("data/raw"))
    rep_file <- version_doctor(quiet = TRUE)
    expect_match(
      rep_file$detail[rep_file$check == "data_raw_link"],
      "regular file"
    )
    fs::file_delete(path_resrepo("data/raw"))
    expect_true(version_relink(quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))
  })
})

test_that("version_doctor diagnoses broken versions/, hooks, gitignore, meta", {
  base_dir <- file.path(tempdir(), "resrepo_doctor_parts")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  dir.create(base_dir)
  withr::defer(fs::dir_delete(base_dir))

  repo_dir <- file.path(base_dir, "repo")
  ext_a <- file.path(base_dir, "ext_a")
  ext_b <- file.path(base_dir, "ext_b")
  dir.create(repo_dir)
  dir.create(ext_a)
  dir.create(ext_b)

  r <- git2r::init(repo_dir, branch = "main")
  git2r::config(r, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(repo_dir, {
    init_resrepo()
    expect_true(version_setup(resources_path = ext_a, quiet = TRUE))

    # 1. broken external /versions link (external storage moved to ext_b)
    fs::dir_copy(file.path(ext_a, "versions"), file.path(ext_b, "versions"))
    fs::dir_delete(ext_a)
    rep_broken_v <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_broken_v$status[rep_broken_v$check == "versions_dir"],
      "error"
    )
    expect_match(
      rep_broken_v$detail[rep_broken_v$check == "versions_dir"],
      "broken"
    )
    expect_true(version_relink(resources_path = ext_b, quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # 2. missing version subfolder inside versions/
    fs::dir_delete(file.path(ext_b, "versions/initial/intermediate"))
    rep_miss_ver <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_miss_ver$status[rep_miss_ver$check == "versions_in_use"],
      "error"
    )
    expect_match(
      rep_miss_ver$detail[rep_miss_ver$check == "versions_in_use"],
      "versions/initial/intermediate"
    )
    expect_true(version_relink(create = TRUE, quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # 3. legacy "versions" in .gitignore -> warning; version_relink() fixes it
    gi <- readLines(path_resrepo(".gitignore"))
    gi[gi == "/versions"] <- "versions"
    writeLines(gi, path_resrepo(".gitignore"))
    git2r::add(path = ".gitignore")
    git2r::commit(message = "legacy gitignore")
    rep_gi_warn <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_gi_warn$status[rep_gi_warn$check == "gitignore"],
      "warning"
    )
    expect_true(version_relink(quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # 4. missing data/raw from .gitignore -> error
    gi_ok <- readLines(path_resrepo(".gitignore"))
    writeLines(gi_ok[gi_ok != "data/raw"], path_resrepo(".gitignore"))
    rep_gi_err <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_gi_err$status[rep_gi_err$check == "gitignore"],
      "error"
    )
    expect_match(
      rep_gi_err$detail[rep_gi_err$check == "gitignore"],
      "data/raw"
    )
    writeLines(gi_ok, path_resrepo(".gitignore"))

    # 5. git hooks: missing, outdated, foreign, and (on Unix) non-executable
    hooks_dir <- git_hooks_dir()
    fs::file_delete(file.path(hooks_dir, "post-commit"))
    rep_h_miss <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_h_miss$status[rep_h_miss$check == "git_hooks"],
      "error"
    )
    expect_match(
      rep_h_miss$detail[rep_h_miss$check == "git_hooks"],
      "post-commit"
    )
    expect_true(version_relink(quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # outdated resrepo hook -> warning
    pc_path <- file.path(hooks_dir, "post-checkout")
    writeLines(c(readLines(pc_path), "# old hook"), pc_path)
    rep_h_old <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_h_old$status[rep_h_old$check == "git_hooks"],
      "warning"
    )
    expect_match(
      rep_h_old$detail[rep_h_old$check == "git_hooks"],
      "post-checkout"
    )
    expect_true(version_relink(quiet = TRUE))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # foreign (non-resrepo) hook -> error; version_relink() wraps it as .local
    pr_path <- file.path(hooks_dir, "post-rewrite")
    writeLines(c("#!/bin/sh", "echo custom hook"), pr_path)
    rep_h_foreign <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_h_foreign$status[rep_h_foreign$check == "git_hooks"],
      "error"
    )
    expect_match(
      rep_h_foreign$detail[rep_h_foreign$check == "git_hooks"],
      "not resrepo's: post-rewrite"
    )
    expect_message(
      expect_true(version_relink(quiet = TRUE)),
      "post-rewrite.local"
    )
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))

    # non-executable hook on Unix -> error
    if (.Platform$OS.type != "windows") {
      fs::file_chmod(file.path(hooks_dir, "post-merge"), "644")
      rep_h_noexec <- version_doctor(quiet = TRUE)
      expect_identical(
        rep_h_noexec$status[rep_h_noexec$check == "git_hooks"],
        "error"
      )
      expect_match(
        rep_h_noexec$detail[rep_h_noexec$check == "git_hooks"],
        "not executable"
      )
      expect_true(version_relink(quiet = TRUE))
      expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))
    }

    # 6. missing per-version .meta file -> warning; missing *_in_use -> error
    init_meta <- path_resrepo("data/version_meta/initial.meta")
    init_meta_lines <- readLines(init_meta)
    fs::file_delete(init_meta)
    rep_meta_warn <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_meta_warn$status[rep_meta_warn$check == "version_meta"],
      "warning"
    )
    writeLines(init_meta_lines, init_meta)

    raw_in_use <- path_resrepo("data/version_meta/raw_in_use.meta")
    raw_in_use_lines <- readLines(raw_in_use)
    fs::file_delete(raw_in_use)
    rep_meta_err <- version_doctor(quiet = TRUE)
    expect_identical(
      rep_meta_err$status[rep_meta_err$check == "version_meta"],
      "error"
    )
    writeLines(raw_in_use_lines, raw_in_use)
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))
  })
})
