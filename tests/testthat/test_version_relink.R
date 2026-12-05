test_that("version_relink works correctly", {
  # knits inst/vignette_example/s01_download_penguins.Rmd, whose data come
  # from palmerpenguins (only suggested)
  skip_if_not_installed("palmerpenguins")
  example_dir <- file.path(tempdir(), "resrepo_example")
  if (dir.exists(example_dir)) {
    fs::dir_delete(example_dir)
  }
  dir.create(example_dir, showWarnings = FALSE)

  # create a subdirectory of example_dir
  sub_dir <- file.path(example_dir, "subdir")
  dir.create(sub_dir, showWarnings = FALSE)

  example_repo <- git2r::init(sub_dir, branch = "main")
  git2r::config(example_repo,
    user.name = "Test",
    user.email = "test@example.org"
  )
  # set our working directory in the git repository
  withr::local_dir(as.character(sub_dir))

  init_resrepo()

  file.copy(
    from = system.file("vignette_example/tux_measurements.csv",
      package = "resrepo"
    ),
    to = path_resrepo("/data/raw/original/tux_measurements.csv"),
    overwrite = TRUE
  )
  file.copy(
    from = system.file("vignette_example/s01_download_penguins.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s01_download_penguins.Rmd"),
    overwrite = TRUE
  )
  # silence knitr
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s01_download_penguins.Rmd"))
    )
  )
  file.copy(
    from = system.file("vignette_example/s02_merge_clean.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s02_merge_clean.Rmd"),
    overwrite = TRUE
  )
  # silence knitr
  suppressMessages(
    capture.output(knit_to_results(path_resrepo("/code/s02_merge_clean.Rmd")))
  )
  file.copy(
    from = system.file("vignette_example/s03_pca.Rmd", package = "resrepo"),
    to = path_resrepo("/code/s03_pca.Rmd"),
    overwrite = TRUE
  )
  # silence knitr
  suppressMessages(
    capture.output(knit_to_results(path_resrepo("/code/s03_pca.Rmd")))
  )
  git2r::add(path = ".")
  git2r::commit(message = "Set up", all = TRUE)


  version_setup(quiet = TRUE, resources_path = NULL)
  # turn this into an older set-up, which ignored any directory called
  # versions
  gitignore_lines <- readLines(path_resrepo(".gitignore"))
  if ("/versions" %in% gitignore_lines) {
    gitignore_lines[gitignore_lines == "/versions"] <- "versions"
    writeLines(gitignore_lines, path_resrepo(".gitignore"))
    git2r::add(path = path_resrepo(".gitignore"))
    git2r::commit(message = "An older set-up")
  }

  # create new data directory where we want to move our data
  new_data_dir <- file.path(example_dir, "new_data_dir")
  dir.create(new_data_dir, showWarnings = FALSE)

  # move versions folder to new_data_dir
  file.rename(
    from = path_resrepo("versions"),
    to = file.path(new_data_dir, "versions")
  )

  # relink the version
  version_relink(
    quiet = TRUE, resources_path = new_data_dir
  )
  # relinking corrected .gitignore, and committed it
  expect_true("/versions" %in% readLines(path_resrepo(".gitignore")))
  expect_false("versions" %in% readLines(path_resrepo(".gitignore")))
  expect_true(git_is_clean())

  expect_true(version_add(
    intermediate_new_version = "new_filtering",
    intermediate_description = "Filtering out some data",
    quiet = TRUE
  ))

  # TODO: add more tests here to check that the relinking worked correctly
})

test_that("move versions from one external data location to another", {
  # knits inst/vignette_example/s01_download_penguins.Rmd, whose data come
  # from palmerpenguins (only suggested)
  skip_if_not_installed("palmerpenguins")
  example_dir <- file.path(tempdir(), "resrepo_example")
  if (dir.exists(example_dir)) {
    fs::dir_delete(example_dir)
  }
  dir.create(example_dir, showWarnings = FALSE)

  # create a subdirectory of example_dir
  sub_dir <- file.path(example_dir, "subdir")
  dir.create(sub_dir, showWarnings = FALSE)

  example_repo <- git2r::init(sub_dir, branch = "main")
  git2r::config(example_repo,
    user.name = "Test",
    user.email = "test@example.org"
  )
  # set our working directory in the git repository
  withr::local_dir(as.character(sub_dir))

  init_resrepo()

  external_data_storage <- file.path(tempdir(), "external_data_storage")
  if (dir.exists(external_data_storage)) {
    fs::dir_delete(external_data_storage)
  }
  dir.create(external_data_storage)

  version_setup(quiet = TRUE, resources_path = external_data_storage)


  file.copy(
    from = system.file("vignette_example/s01_download_penguins.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s01_download_penguins.Rmd"),
    overwrite = TRUE
  )
  file.copy(
    from = system.file("vignette_example/s02_merge_clean.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s02_merge_clean.Rmd"),
    overwrite = TRUE
  )
  file.copy(
    from = system.file("vignette_example/s03_pca.Rmd", package = "resrepo"),
    to = path_resrepo("/code/s03_pca.Rmd"),
    overwrite = TRUE
  )

  file.copy(
    from = system.file("vignette_example/tux_measurements.csv",
      package = "resrepo"
    ),
    to = path_resrepo("/data/raw/original/tux_measurements.csv"),
    overwrite = TRUE
  )

  # silence knitr
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s01_download_penguins.Rmd"))
    )
  )
  # silence knitr
  suppressMessages(
    capture.output(knit_to_results(path_resrepo("/code/s02_merge_clean.Rmd")))
  )
  # silence knitr
  suppressMessages(
    capture.output(knit_to_results(path_resrepo("/code/s03_pca.Rmd")))
  )


  # write a text file to ../data/raw/original to check the link works
  write.csv("blah", path_resrepo("/data/raw/original/my_new_file1.csv"),
    row.names = FALSE
  )
  # read csv from the versions folder to check link worked
  df_check <- read.csv(path_resrepo("data/raw/original/my_new_file1.csv"))
  expect_equal(as.character(df_check), "blah")

  # create another external data storage folder
  new_external_data_storage <- file.path(tempdir(), "new_external_data_storage")

  # create new data directory where we want to move our data
  dir.create(new_external_data_storage, showWarnings = FALSE)

  # move versions folder to new_data_dir
  file.rename(
    from = "../../external_data_storage/versions",
    to = file.path(new_external_data_storage, "versions")
  )

  list.files(file.path(new_external_data_storage, "versions"))
  list.files("../../external_data_storage/versions")

  # relink the version
  version_relink(quiet = TRUE, resources_path = new_external_data_storage)

  # write a text file to ../data/raw/original to check the link works
  write.csv("blah", path_resrepo("/data/raw/original/my_new_file1.csv"),
    row.names = FALSE
  )

  # read csv from the versions folder to check link worked
  df_check <- read.csv(path_resrepo("data/raw/original/my_new_file1.csv"))

  expect_equal(as.character(df_check), "blah")
})


# TODO handle case where user may try to move one subfolder of versions - give
# an informative error and note in the vignette that all versions must be in the
# same place!

test_that("resources_path is named as given, without resolving links", {
  links_dir <- file.path(tempdir(), "resrepo_resources_links")
  if (dir.exists(links_dir)) {
    fs::dir_delete(links_dir)
  }
  dir.create(file.path(links_dir, "store_b"), recursive = TRUE)
  dir.create(file.path(links_dir, "parent", "versions"), recursive = TRUE)
  # a link called versions is the versions directory itself (its target's
  # name used to be taken, giving <link>/versions)
  fs::link_create(
    file.path(links_dir, "store_b"), file.path(links_dir, "versions")
  )
  expect_identical(
    resources_versions_path(file.path(links_dir, "versions")),
    file.path(links_dir, "versions")
  )
  # a link with another name holds versions/, even if it points to a
  # directory called versions
  fs::link_create(
    file.path(links_dir, "parent", "versions"),
    file.path(links_dir, "my_store")
  )
  expect_identical(
    resources_versions_path(file.path(links_dir, "my_store")),
    file.path(links_dir, "my_store", "versions")
  )
  fs::dir_delete(links_dir)
})

test_that("version_relink handles partial failures, stale links and local", {
  base_dir <- file.path(tempdir(), "resrepo_relink_robust")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  ext1 <- file.path(base_dir, "ext1")
  ext2 <- file.path(base_dir, "ext2")
  orig <- file.path(base_dir, "orig")
  cl <- file.path(base_dir, "clone")
  dir.create(ext1, recursive = TRUE)
  dir.create(ext2, recursive = TRUE)
  dir.create(orig, recursive = TRUE)
  withr::defer(fs::dir_delete(base_dir))

  r_orig <- git2r::init(orig, branch = "main")
  git2r::config(r_orig, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(orig, {
    init_resrepo()
    version_setup(quiet = TRUE, resources_path = ext1)
    version_add(
      intermediate_new_version = "v2",
      intermediate_description = "v2", push = FALSE, quiet = TRUE
    )
  })
  fs::dir_copy(file.path(ext1, "versions"), file.path(ext2, "versions"))
  git2r::clone(orig, local_path = cl, branch = "v2", progress = FALSE)
  git2r::config(git2r::repository(cl),
    user.name = "Test", user.email = "test@example.org"
  )

  withr::with_dir(cl, {
    # 1. partial failure (stray file in data/raw) must not leave /versions
    # wedging retries
    dir.create("data/raw", recursive = TRUE)
    writeLines("stray", "data/raw/stray.txt")
    expect_error(
      version_relink(quiet = TRUE, resources_path = ext1),
      "already exists and is not empty"
    )
    expect_false(fs::is_link("versions"))
    fs::dir_delete("data/raw")
    # a regular file at data/raw is also rejected before modifying /versions
    writeLines("not a dir", "data/raw")
    expect_error(
      version_relink(quiet = TRUE, resources_path = ext1),
      "is a file"
    )
    expect_false(fs::is_link("versions"))
    fs::file_delete("data/raw")
    expect_true(version_relink(quiet = TRUE, resources_path = ext1))
    expect_identical(get_versions_in_use()$intermediate, "v2")

    # 2. single missing link is repaired cleanly
    fs::link_delete("data/raw")
    expect_true(version_relink(quiet = TRUE, resources_path = ext1))
    expect_identical(get_versions_in_use()$raw, "starting")

    # 3. stale / old absolute link is repaired when relocating to ext2
    fs::link_delete("data/intermediate")
    fs::link_create(
      file.path(ext1, "versions/initial/intermediate"),
      "data/intermediate"
    )
    expect_true(version_relink(quiet = TRUE, resources_path = ext2))
    expect_identical(get_versions_in_use()$intermediate, "v2")

    # 4. dangling /versions + missing data/raw is repaired cleanly; with
    # resources_path = NULL and create = TRUE, a broken link stops cleanly
    fs::dir_delete(ext2)
    expect_no_warning(expect_error(
      version_relink(quiet = TRUE, resources_path = NULL, create = TRUE),
      "is broken"
    ))
    fs::link_delete("data/raw")
    expect_true(version_relink(quiet = TRUE, resources_path = ext1))
    expect_identical(get_versions_in_use()$raw, "starting")

    # 5. switching back from external storage to local versions/ works
    fs::link_delete("versions")
    fs::dir_copy(file.path(ext1, "versions"), "versions")
    expect_true(version_relink(quiet = TRUE, resources_path = NULL))
    expect_identical(get_versions_in_use()$intermediate, "v2")

    # 6. old .gitignore ('versions') is not committed on a detached HEAD
    gi <- readLines(".gitignore")
    gi[gi == "/versions"] <- "versions"
    writeLines(gi, ".gitignore")
    git2r::add(path = ".gitignore")
    git2r::commit(message = "old gitignore")
    head_sha <- git2r::sha(git2r::revparse_single(revision = "HEAD"))
    git2r::checkout(git2r::commits(n = 1)[[1]])
    expect_true(git2r::is_detached())
    expect_message(
      version_relink(quiet = TRUE, resources_path = NULL),
      "please commit .gitignore"
    )
    expect_identical(
      git2r::sha(git2r::revparse_single(revision = "HEAD")), head_sha
    )

    # 7. without git user.name/email configured, fix_versions_ignore() leaves
    # .gitignore for the user instead of failing on default_signature()
    git2r::checkout(branch = "v2", force = TRUE)
    git2r::config(git2r::repository(cl), user.name = "", user.email = "")
    expect_message(
      expect_true(version_relink(quiet = TRUE, resources_path = NULL)),
      "please commit .gitignore"
    )
    expect_true("/versions" %in% readLines(".gitignore"))
  })
})
