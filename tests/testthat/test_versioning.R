# this file tests several functions related to versioning
test_that("versioning", {
  # knits inst/vignette_example/s01_download_penguins.Rmd, whose data come
  # from palmerpenguins (only suggested)
  skip_if_not_installed("palmerpenguins")
  ############
  # start setting up a temp dir for the git repository
  example_dir <- file.path(tempdir(), "resrepo_example")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(example_dir)) {
    fs::dir_delete(example_dir)
  }
  # create the directory for this test
  dir.create(example_dir, showWarnings = FALSE)
  example_repo <- git2r::init(example_dir, branch = "main")
  git2r::config(example_repo,
    user.name = "Test",
    user.email = "test@example.org"
  )
  # set our working directory in the git repository
  withr::local_dir(as.character(example_dir))
  ############
  # initialise the repository and add the relevant files
  init_resrepo()
  expect_true(file.copy(
    from = system.file("vignette_example/tux_measurements.csv",
      package = "resrepo"
    ),
    to = path_resrepo("/data/raw/original/tux_measurements.csv"),
    overwrite = TRUE
  ))
  expect_true(file.copy(
    from = system.file("vignette_example/s01_download_penguins.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s01_download_penguins.Rmd"),
    overwrite = TRUE
  ))
  # silence knitr
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s01_download_penguins.Rmd"))
    )
  )
  expect_true(file.copy(
    from = system.file("vignette_example/s02_merge_clean.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s02_merge_clean.Rmd"),
    overwrite = TRUE
  ))
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s02_merge_clean.Rmd"))
    )
  )
  expect_true(file.copy(
    from = system.file("vignette_example/s03_pca.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s03_pca.Rmd"),
    overwrite = TRUE
  ))
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s03_pca.Rmd"))
    )
  )
  git2r::add(path = ".")
  suppressMessages(
    capture.output(
      git2r::commit(message = "Save plot", all = TRUE)
    )
  )
  # check that we are on main and there is nothing to commit
  expect_true(git2r::is_head(git2r::branches()$main))
  # check that all elements of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())

  ############
  # set up versioning
  expect_true(version_setup(quiet = TRUE))
  # a second call says the repository is versioned already, and still
  # returns TRUE as documented (it used to return NULL)
  expect_message(
    setup_again <- version_setup(quiet = TRUE),
    "already been versioned"
  )
  expect_true(setup_again)
  # test that the link to data raw is working correctly
  expect_true(setequal(
    list.files(path_resrepo("/data/raw")),
    c("original", "README.md", "s01_download_penguins")
  ))
  # check that we are still in main with nothing to commit
  expect_true(git2r::is_head(git2r::branches()$main))
  # check that all element of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())

  #########
  # fail to add another version if we have changes to commit
  write.csv("blah", path_resrepo("/code/random_code.R"))
  expect_error(
    version_add(
      intermediate_new_version = "new_filtering",
      intermediate_description = "Filtering out some data",
      quiet = TRUE
    ),
    "You have uncommitted changes;"
  )
  file.remove(path_resrepo("/code/random_code.R"))

  ############
  # add another version
  expect_true(version_add(
    intermediate_new_version = "new_filtering",
    intermediate_description = "Filtering out some data", quiet = TRUE
  ))
  # check that we are on a new branch and there is nothing to commit
  expect_true(git2r::is_head(git2r::branches()$new_filtering))
  # copy the new penguin filtering script
  file.copy(
    from = system.file("vignette_example/new_filtering/s02_merge_clean.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("code/s02_merge_clean.Rmd"),
    overwrite = TRUE
  )
  # knit the new script
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("code/s02_merge_clean.Rmd"))
    )
  )
  # commit changes
  suppressMessages(
    capture.output(
      git2r::commit(message = "Remove penguins", all = TRUE)
    )
  )
  # check that allelement of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())
  # check that we created the correct resources and that the links are correct
  expect_true(dir.exists(path_resrepo("versions/new_filtering/intermediate")))
  expect_false(
    dir.exists(
      path_resrepo("versions/new_filtering/raw")
    )
  )

  # check that the links point to the right places
  write.csv("blah", path_resrepo("/data/intermediate/my_new_file1.csv"))
  expect_true(
    file.exists(
      path_resrepo(
        "/versions/new_filtering/intermediate/my_new_file1.csv"
      )
    )
  )
  # the repo should still have a clean working directory
  expect_true(git_is_clean())
  ##########
  # move back to main and check that we use the correct version (initial)
  # note that we need to use system2 to run git commands as
  # git2r::checkout does not trigger hooks
  # TODO this is noisy, we should suppress the output

  suppressMessages(
    capture.output(
      system2("git", args = c("checkout main"))
    )
  )
  expect_true(git2r::is_head(git2r::branches()$main))
  expect_true(grep("starting", fs::link_path("./data/raw")) == 1)

  expect_true(grep("initial", fs::link_path("./data/intermediate")) == 1)
  # the links made by the git hook are relative, and must still be accepted
  # as correct (they used to give "The link to the raw data is incorrect")
  expect_identical(
    get_versions_in_use(),
    list(raw = "starting", intermediate = "initial")
  )
  # and update_links() leaves correct links alone
  expect_silent(update_links())
  # when only the intermediate link is missing, update_links() remakes it
  # and says so (the message used to come only with the raw link)
  fs::link_delete("./data/intermediate")
  expect_message(update_links(), "Links updated")
  expect_true(grep("initial", fs::link_path("./data/intermediate")) == 1)

  # Check that data/intermediate now points to the unfiltered penguin data
  penguins_initial <- read.csv(path_resrepo(
    "data/intermediate/s02_merge_clean/penguins_na_omit.csv"
  ))
  penguins_new_filtering <- read.csv(
    "versions/new_filtering/intermediate/s02_merge_clean/penguins_na_omit.csv"
  )
  expect_true(nrow(penguins_initial) > nrow(penguins_new_filtering))
  #########
  # merge new_filtering into main
  suppressMessages(
    capture.output(
      git_res <- system2("git", args = c("merge new_filtering"))
    )
  )
  # we are still in main
  expect_true(git2r::is_head(git2r::branches()$main))
  # but the data version is new_filtering as a consequence of the merge
  expect_true(grep("new_filtering", fs::link_path("./data/intermediate")) == 1)
  expect_identical(get_versions_in_use()$intermediate, "new_filtering")
  penguins <- read.csv(path_resrepo(
    "data/intermediate/s02_merge_clean/penguins_na_omit.csv"
  ))
  expect_true(nrow(penguins) == nrow(penguins_new_filtering))
})

# this file tests several functions related to versioning
test_that("versioning with resources_path argument", {
  withr::local_dir(as.character(tempdir()))
  ############
  # start setting up a temp dir for the git repository
  example_dir <- file.path(tempdir(), "resrepo_example")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(example_dir)) {
    fs::dir_delete(example_dir)
  }
  # create the directory for this test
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
  # check that we are on main and there is nothing to commit
  expect_true(git2r::is_head(git2r::branches()$main))
  # check that all elements of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())

  ############
  # set up versioning
  external_data_storage <- file.path(tempdir(), "external_data_storage")
  # erase everything from the data storage folder
  if (dir.exists(external_data_storage)) {
    fs::dir_delete(external_data_storage)
  }
  # create the folder for data storage
  dir.create(external_data_storage, showWarnings = FALSE)
  expect_true(version_setup(
    resources_path = external_data_storage,
    quiet = TRUE
  ))
  # only the versions directory at the root is ignored (the line used to be
  # "versions", which ignored any directory called versions)
  expect_true("/versions" %in% readLines(path_resrepo(".gitignore")))
  dir.create(path_resrepo("results/versions"))
  write.csv("blah", path_resrepo("results/versions/table.csv"))
  expect_length(git2r::status()$untracked, 1)
  fs::dir_delete(path_resrepo("results/versions"))
  # copy in some data
  file.copy(
    from = system.file("vignette_example/tux_measurements.csv",
      package = "resrepo"
    ),
    to = path_resrepo("/data/raw/original/tux_measurements.csv"),
    overwrite = TRUE
  )
  # test that the link to data raw is working correctly
  expect_true(setequal(
    list.files(path_resrepo("/data/raw")),
    c("original", "README.md")
  ))
  # check that we are still in main with nothing to commit
  expect_true(git2r::is_head(git2r::branches()$main))
  # check that all element of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())

  ############
  # add another version
  expect_true(version_add(
    intermediate_new_version = "new_filtering",
    intermediate_description = "Filtering out some data", quiet = TRUE
  ))
  # check that we are on a new branch and there is nothing to commit
  expect_true(git2r::is_head(git2r::branches()$new_filtering))
  # check that allelement of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())
  # check that we created the correct resources and that the links are correct
  expect_true(dir.exists(path_resrepo("versions/new_filtering/intermediate")))
  expect_true(
    dir.exists(
      path_resrepo("versions/new_filtering/intermediate")
    )
  )

  # check that the links point to the right places
  # raw should still be in the starting version
  write.csv("blah", path_resrepo("/data/raw/original/my_new_file1.csv"))
  expect_true(
    file.exists(
      path_resrepo(
        "/versions/starting/raw/original/my_new_file1.csv"
      )
    )
  )
  # the repo should still have a clean working directory
  expect_true(git_is_clean())

  # wrong arguments are caught before the git branch is created (they used
  # to leave us on a new branch, with a half-made version)
  expect_error(
    version_add(
      intermediate_new_version = "bad_source",
      intermediate_source = "not_a_version",
      intermediate_description = "A wrong source", quiet = TRUE
    ),
    "source version not_a_version does not exist"
  )
  expect_error(
    version_add(
      intermediate_new_version = "no_raw_description",
      raw_new_version = "new_raw",
      intermediate_description = "No description for raw", quiet = TRUE
    ),
    "description for the new raw version"
  )
  # no branch was created, and we are still on new_filtering
  expect_false(any(
    c("bad_source", "no_raw_description") %in% names(git2r::branches())
  ))
  expect_true(git2r::is_head(git2r::branches()$new_filtering))
  expect_true(git_is_clean())

  # an existing version cannot be added again, even on a new branch (it used
  # to be copied inside the existing version, overwriting its meta file)
  expect_error(
    version_add(
      intermediate_new_version = "initial", git_branch = "initial_again",
      intermediate_description = "An existing version", quiet = TRUE
    ),
    "version initial already exists"
  )
  expect_error(
    version_add(
      intermediate_new_version = "new_intermediate",
      raw_new_version = "starting", raw_description = "An existing version",
      intermediate_description = "A new version", quiet = TRUE
    ),
    "version starting already exists"
  )
  expect_false(any(
    c("initial_again", "new_intermediate") %in% names(git2r::branches())
  ))
  # the existing version is left untouched (the copy used to be nested in
  # it, here as versions/initial/new_filtering, and its meta file overwritten)
  expect_identical(dir(path_resrepo("versions/initial")), "intermediate")
  expect_identical(
    utils::read.csv(path_resrepo("data/version_meta/initial.meta"))$description,
    "the initial version intermediate data"
  )

  # the source must hold the data to copy (starting holds only raw data)
  expect_error(
    version_add(
      intermediate_new_version = "from_raw", intermediate_source = "starting",
      intermediate_description = "From a raw version", quiet = TRUE
    ),
    "source version starting has no intermediate data"
  )
  # raw_source is ignored without raw_new_version (it used to be checked for
  # raw data, and an intermediate version was refused)
  expect_true(version_add(
    intermediate_new_version = "ignored_raw_source", raw_source = "initial",
    intermediate_description = "raw_source is ignored", quiet = TRUE
  ))

  # a version can hold both raw and intermediate data; a new intermediate
  # version made from it gets only the intermediate data (the raw data used
  # to be copied too)
  expect_true(version_add(
    intermediate_new_version = "both", raw_new_version = "both",
    intermediate_description = "New intermediate",
    raw_description = "New raw", quiet = TRUE
  ))
  expect_true(dir.exists(path_resrepo("versions/both/raw")))
  # both versions are described in the shared meta file (the raw row used to
  # overwrite the intermediate one)
  both_meta <- utils::read.csv(path_resrepo("data/version_meta/both.meta"))
  expect_identical(both_meta$data, c("intermediate", "raw"))
  expect_identical(both_meta$description, c("New intermediate", "New raw"))
  expect_true(version_add(
    intermediate_new_version = "from_both",
    intermediate_description = "From both", quiet = TRUE
  ))
  expect_true(dir.exists(path_resrepo("versions/from_both/intermediate")))
  expect_false(dir.exists(path_resrepo("versions/from_both/raw")))

  # a remote on a local path (e.g. a bare repository on a shared drive) is
  # pushed to without credentials (it used to stop with "Unsupported Git URL
  # format")
  bare_dir <- file.path(tempdir(), "resrepo_bare.git")
  if (dir.exists(bare_dir)) {
    fs::dir_delete(bare_dir)
  }
  dir.create(bare_dir)
  git2r::init(bare_dir, bare = TRUE)
  git2r::remote_add(name = "origin", url = bare_dir)
  expect_true(version_add(
    intermediate_new_version = "pushed",
    intermediate_description = "Pushed to a local remote", quiet = TRUE
  ))
  bare_branches <- function() {
    names(git2r::branches(git2r::repository(bare_dir), flags = "local"))
  }
  expect_true("pushed" %in% bare_branches())
  # with push = FALSE, the version is created but not pushed
  expect_true(version_add(
    intermediate_new_version = "not_pushed",
    intermediate_description = "Kept local", push = FALSE, quiet = TRUE
  ))
  expect_true(git2r::is_head(git2r::branches()$not_pushed))
  expect_false("not_pushed" %in% bare_branches())

  # an error half-way is undone: back on the branch we started from, with
  # no new branch, version directory or meta file, and the links restored
  # (it used to leave us on the new branch, already pushed, with a partial
  # version)
  local({
    local_mocked_bindings(
      data_dir_link = function(...) stop("simulated failure")
    )
    expect_message(
      expect_error(
        version_add(
          intermediate_new_version = "failed",
          intermediate_description = "Fails half-way", quiet = TRUE
        ),
        "simulated failure"
      ),
      "changes were undone"
    )
  })
  expect_true(git2r::is_head(git2r::branches()$not_pushed))
  expect_false("failed" %in% names(git2r::branches()))
  expect_false("failed" %in% bare_branches())
  expect_false(dir.exists(path_resrepo("versions/failed")))
  expect_false(file.exists(path_resrepo("data/version_meta/failed.meta")))
  expect_true(git_is_clean())
  expect_identical(get_versions_in_use()$intermediate, "not_pushed")

  # names that the file system reserves give an empty name, and are refused
  # (they used to point to versions/ itself, which the undo then deleted,
  # with all the data)
  for (reserved in c("aux", "con", "..")) {
    expect_error(
      suppressWarnings(version_add(
        intermediate_new_version = reserved,
        intermediate_description = "A reserved name", quiet = TRUE
      )),
      "is not a valid name for a version"
    )
  }
  expect_true(dir.exists(path_resrepo("versions/starting/raw")))
  expect_true(dir.exists(path_resrepo("versions/initial/intermediate")))

  # a failed push keeps the version, with a warning (the branch used to be
  # pushed first, so a failed push stopped version_add() on the new branch)
  git2r::remote_set_url(
    name = "origin", url = file.path(tempdir(), "no_such_remote.git")
  )
  expect_warning(
    version_add(
      intermediate_new_version = "push_fails",
      intermediate_description = "The push fails", quiet = TRUE
    ),
    "could not be pushed"
  )
  expect_true(git2r::is_head(git2r::branches()$push_fails))
  expect_true(dir.exists(path_resrepo("versions/push_fails/intermediate")))
  expect_identical(get_versions_in_use()$intermediate, "push_fails")
  expect_true(git_is_clean())

  # on a detached HEAD there is no branch to return to: refused before any
  # change (the undo used to fail, losing the original error)
  system2("git", c("checkout", "-q", "--detach"), stdout = FALSE)
  expect_error(
    version_add(
      intermediate_new_version = "detached",
      intermediate_description = "On a detached HEAD", quiet = TRUE
    ),
    "detached HEAD"
  )
  expect_false(dir.exists(path_resrepo("versions/detached")))
  system2("git", c("checkout", "-q", "push_fails"), stdout = FALSE)

  # if a step of the undo fails, the others still run, the original error is
  # kept, and a warning lists what could not be undone (an error in the undo
  # used to replace the original one, and skip the other steps)
  local({
    local_mocked_bindings(
      data_dir_link = function(...) stop("simulated failure"),
      update_links = function(...) stop("simulated undo failure")
    )
    expect_warning(
      expect_error(
        version_add(
          intermediate_new_version = "failed_undo",
          intermediate_description = "Fails, and so does the undo",
          quiet = TRUE
        ),
        "simulated failure"
      ),
      "could not be undone: restore the links"
    )
  })
  expect_true(git2r::is_head(git2r::branches()$push_fails))
  expect_false("failed_undo" %in% names(git2r::branches()))
  expect_false(dir.exists(path_resrepo("versions/failed_undo")))
})

test_that(paste0(
  "check that you cannot add a new data raw version ",
  "without a new data intermediate version"
), {
  withr::local_dir(as.character(tempdir()))
  ############
  # start setting up a temp dir for the git repository
  example_dir <- file.path(tempdir(), "resrepo_example")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(example_dir)) {
    fs::dir_delete(example_dir)
  }
  # create the directory for this test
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
  # check that we are on main and there is nothing to commit
  expect_true(git2r::is_head(git2r::branches()$main))
  # check that all elements of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())

  expect_true(version_setup(quiet = TRUE))

  # Try adding a version of data raw without adding a new version of
  # data intermediate
  expect_error(version_add(
    raw_new_version = "new_raw_version",
    raw_description = "A new version of raw data",
    quiet = TRUE
  ), "You must provide a name for the new intermediate version")
  # path is deprecated, and says so (a positional name used to land there
  # silently)
  expect_warning(
    expect_error(
      version_add("v2", intermediate_description = "Positional", quiet = TRUE),
      "You must provide a name"
    ),
    "'path' of version_add\\(\\) is deprecated"
  )
})


test_that("resources_path cannot be set to git root", {
  withr::local_dir(as.character(tempdir()))
  ############
  # start setting up a temp dir for the git repository
  example_dir <- file.path(tempdir(), "resrepo_example")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(example_dir)) {
    fs::dir_delete(example_dir)
  }
  # create the directory for this test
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
  # check that we are on main and there is nothing to commit
  expect_true(git2r::is_head(git2r::branches()$main))
  # check that all elements of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())
  ######## Currently, this test does not work, see version_setup ########

  # find git root
  git_root <- find_git_root()
  expect_error(
    version_setup(git_root, quiet = TRUE),
    "resources_path cannot be the root directory of the repository"
  )
  root_full_path <- getwd()
  expect_error(
    version_setup(root_full_path, quiet = TRUE),
    "resources_path cannot be the root directory of the repository"
  )
  # the root is also refused when the working directory is a subdirectory of
  # the repository (it used to be compared with the working directory)
  withr::with_dir(path_resrepo("code"), {
    expect_error(
      version_setup(resources_path = root_full_path, quiet = TRUE),
      "resources_path cannot be the root directory of the repository"
    )
    expect_error(
      version_relink(resources_path = root_full_path, quiet = TRUE),
      "resources_path cannot be the root directory of the repository"
    )
  })
  # nor a directory inside the repository (it used to be accepted, and its
  # data were not ignored by git)
  expect_error(
    version_setup(resources_path = path_resrepo("code"), quiet = TRUE),
    "or a directory inside it"
  )
})

test_that("links inside the repository survive moving it", {
  # Windows junctions are always absolute
  skip_on_os("windows")
  example_dir <- file.path(tempdir(), "resrepo_to_move")
  moved_dir <- file.path(tempdir(), "resrepo_moved")
  # wipe the directories in case they have been left behind
  for (old_dir in c(example_dir, moved_dir)) {
    if (dir.exists(old_dir)) {
      fs::dir_delete(old_dir)
    }
  }
  dir.create(example_dir)
  example_repo <- git2r::init(example_dir, branch = "main")
  git2r::config(example_repo,
    user.name = "Test",
    user.email = "test@example.org"
  )
  withr::with_dir(example_dir, {
    init_resrepo()
    version_setup(quiet = TRUE)
    # the links are relative, like those of the git hooks (they used to be
    # absolute, and pointed to the old location once the repository moved)
    expect_identical(
      as.character(fs::link_path("data/raw")), "../versions/starting/raw"
    )
  })
  # move the repository
  file.rename(example_dir, moved_dir)
  withr::with_dir(moved_dir, {
    expect_true(dir.exists("data/raw"))
    expect_identical(
      get_versions_in_use(),
      list(raw = "starting", intermediate = "initial")
    )
    # new versions get relative links too
    expect_true(version_add(
      intermediate_new_version = "after_move",
      intermediate_description = "After moving", push = FALSE, quiet = TRUE
    ))
    expect_identical(
      as.character(fs::link_path("data/intermediate")),
      "../versions/after_move/intermediate"
    )
  })
  fs::dir_delete(moved_dir)
})

test_that("links to external storage are absolute", {
  example_dir <- file.path(tempdir(), "resrepo_relative_storage")
  storage_dir <- file.path(tempdir(), "resrepo_storage_rel")
  for (old_dir in c(example_dir, storage_dir)) {
    if (dir.exists(old_dir)) {
      fs::dir_delete(old_dir)
    }
  }
  dir.create(example_dir)
  dir.create(storage_dir)
  example_repo <- git2r::init(example_dir, branch = "main")
  git2r::config(example_repo,
    user.name = "Test",
    user.email = "test@example.org"
  )
  withr::with_dir(example_dir, {
    init_resrepo()
    # a resources_path given relative to the working directory (the link
    # used to keep it as given, which breaks when the repository moves, and
    # is read from the wrong place when run from a subdirectory)
    version_setup(quiet = TRUE, resources_path = "../resrepo_storage_rel")
    expect_true(fs::is_absolute_path(fs::link_path("versions")))
    expect_true(dir.exists("data/raw"))
  })
  fs::dir_delete(c(example_dir, storage_dir))
})

test_that("git hooks keep existing hooks, and work in worktrees", {
  # the hooks are bash scripts; not checked on Windows
  skip_on_os("windows")
  hooks_example <- file.path(tempdir(), "resrepo_hooks")
  worktree_dir <- file.path(tempdir(), "resrepo_hooks_worktree")
  # wipe the directories in case they have been left behind
  for (old_dir in c(hooks_example, worktree_dir)) {
    if (dir.exists(old_dir)) {
      fs::dir_delete(old_dir)
    }
  }
  dir.create(hooks_example)
  example_repo <- git2r::init(hooks_example, branch = "main")
  git2r::config(example_repo,
    user.name = "Test",
    user.email = "test@example.org"
  )
  withr::with_dir(hooks_example, {
    init_resrepo()
    # a worktree, versioned below (its .git is a file)
    system2("git", c("worktree", "add", "-q", "-b", "wt", worktree_dir))
    # a post-checkout hook from another tool (e.g. git-lfs) is kept, and run
    # (it used to be overwritten)
    other_hook <- c("#!/bin/bash", "echo ran > other_hook_ran.txt")
    writeLines(other_hook, ".git/hooks/post-checkout")
    Sys.chmod(".git/hooks/post-checkout", mode = "0755")
    expect_message(version_setup(quiet = TRUE), "post-checkout.local")
    expect_identical(readLines(".git/hooks/post-checkout.local"), other_hook)
    expect_true(resrepo:::is_resrepo_hook(".git/hooks/post-checkout"))
    system2("git", c("checkout", "-q", "-b", "other"))
    expect_true(file.exists("other_hook_ran.txt"))
    expect_true(dir.exists("data/raw"))
  })
  # in a worktree, where .git is a file, version_setup() installs the hooks
  # where git looks for them (it used to fail at the end, after moving the
  # data)
  withr::with_dir(worktree_dir, {
    expect_true(version_setup(quiet = TRUE))
  })
  expect_true(resrepo:::is_resrepo_hook(
    file.path(hooks_example, ".git", "hooks", "post-merge")
  ))
  fs::dir_delete(c(worktree_dir, hooks_example))

  # hooks shared through core.hooksPath: a warning when installing them, and
  # they do nothing in another repository (git checkout used to fail there)
  shared_hooks <- file.path(tempdir(), "resrepo_shared_hooks")
  other_repo_dir <- file.path(tempdir(), "resrepo_not_versioned")
  for (old_dir in c(shared_hooks, other_repo_dir, hooks_example)) {
    if (dir.exists(old_dir)) {
      fs::dir_delete(old_dir)
    }
  }
  dir.create(shared_hooks)
  dir.create(hooks_example)
  dir.create(other_repo_dir)
  for (repo_dir in c(hooks_example, other_repo_dir)) {
    repo <- git2r::init(repo_dir, branch = "main")
    git2r::config(repo, user.name = "Test", user.email = "test@example.org")
    system2("git", c("-C", repo_dir, "config", "core.hooksPath", shared_hooks))
  }
  withr::with_dir(hooks_example, {
    init_resrepo()
    expect_warning(version_setup(quiet = TRUE), "core.hooksPath")
  })
  expect_true(file.exists(file.path(shared_hooks, "post-checkout")))
  writeLines("x", file.path(other_repo_dir, "file.txt"))
  git2r::add(git2r::repository(other_repo_dir), "file.txt")
  git2r::commit(git2r::repository(other_repo_dir), message = "A file")
  checkout_status <- system2(
    "git", c("-C", other_repo_dir, "checkout", "-q", "-b", "feature"),
    stdout = FALSE, stderr = FALSE
  )
  expect_identical(checkout_status, 0L)
  fs::dir_delete(c(shared_hooks, other_repo_dir, hooks_example))
})

test_that("get_resrepo_git_creds reads the origin remote", {
  creds_dir <- file.path(tempdir(), "resrepo_creds")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(creds_dir)) {
    fs::dir_delete(creds_dir)
  }
  dir.create(creds_dir)
  git2r::init(creds_dir, branch = "main")
  # delete the repository at the end (after leaving it)
  withr::defer(fs::dir_delete(creds_dir))
  withr::local_dir(creds_dir)
  # without remotes there is nothing to push to
  expect_identical(get_resrepo_git_creds()$type, "none")
  # with several remotes, only origin is used (it used to fail with "the
  # condition has length > 1")
  git2r::remote_add(name = "origin", url = "git@github.com:user/repo.git")
  git2r::remote_add(name = "upstream", url = "git@github.com:other/repo.git")
  creds <- get_resrepo_git_creds()
  expect_identical(creds$type, "ssh")
  expect_identical(creds$url, "git@github.com:user/repo.git")
  # ssh urls can also use the ssh:// scheme (they used to be unsupported)
  git2r::remote_set_url(name = "origin", url = "ssh://git@github.com/u/r.git")
  expect_identical(get_resrepo_git_creds()$type, "ssh")
  # https: the token is found however gitcreds stores it, for any host (it
  # used to be parsed from the gitcreds cache variable, so a token given on
  # its own, or for a host other than github.com, gave empty credentials)
  git2r::remote_set_url(name = "origin", url = "https://github.com/u/r.git")
  withr::local_envvar(GITHUB_PAT_GITHUB_COM = "ghp_fake_token")
  creds <- get_resrepo_git_creds()
  expect_identical(creds$type, "https")
  expect_identical(creds$github_pat$password, "ghp_fake_token")
  git2r::remote_set_url(name = "origin", url = "https://gitlab.com/u/r.git")
  withr::local_envvar(GITHUB_PAT_GITLAB_COM = "glpat_fake_token")
  expect_identical(
    get_resrepo_git_creds()$github_pat$password, "glpat_fake_token"
  )
})

test_that("clone a versioned repo", {
  directory_penguins <- file.path(tempdir(), "resrepo_penguins")
  if (!dir.exists(directory_penguins)) dir.create(directory_penguins)

  # clone the penguin repository (public)
  cloned_penguins <- git2r::clone(
    "https://github.com/EvolEcolGroup/resrepo_penguins",
    local_path = directory_penguins,
    branch = "test_intermediate_description4",
    progress = FALSE
  )
  git2r::config(cloned_penguins,
    user.name = "Test",
    user.email = "test@example.org"
  )

  withr::local_dir(as.character(directory_penguins))
  expect_true(read.table("data/version_meta/intermediate_in_use.meta") ==
    "test_intermediate_description4") # nolint

  # relinking to a folder without the versions in use (e.g. a typo) stops,
  # and links nothing (it used to create the versions there, empty)
  empty_storage <- file.path(tempdir(), "empty_storage")
  if (dir.exists(empty_storage)) {
    fs::dir_delete(empty_storage)
  }
  dir.create(empty_storage)
  expect_error(
    version_relink(quiet = TRUE, resources_path = empty_storage),
    "no versions in"
  )
  expect_false(fs::is_link(path_resrepo("data/raw")))
  expect_false(dir.exists(path_resrepo("versions")))
  # resources_path cannot be inside the repository
  expect_error(
    version_relink(quiet = TRUE, resources_path = path_resrepo("code")),
    "or a directory inside it"
  )
  # with create = TRUE, the versions in use are created, empty
  expect_true(version_relink(
    quiet = TRUE, resources_path = empty_storage, create = TRUE
  ))
  expect_true(
    dir.exists(file.path(empty_storage, "versions", "starting", "raw"))
  )

  # create new external folder for data, which holds versions/ with the
  # versions in use (and initial, used on main)
  external_data_storage_new <- file.path(tempdir(), "external_data_storage_new")
  if (dir.exists(external_data_storage_new)) {
    fs::dir_delete(external_data_storage_new)
  }
  raw_path <- file.path(external_data_storage_new, "versions/starting/raw")
  dir.create(raw_path, recursive = TRUE)
  for (intermediate_version in c("test_intermediate_description4", "initial")) {
    dir.create(
      file.path(
        external_data_storage_new, "versions", intermediate_version,
        "intermediate"
      ),
      recursive = TRUE
    )
  }
  file.copy(
    from = system.file("vignette_example/tux_measurements.csv",
      package = "resrepo"
    ),
    to = raw_path,
    overwrite = TRUE
  )

  # relink to the external storage (the repository is linked already, to the
  # empty versions above, so this relocates them)
  expect_true(version_relink(
    quiet = TRUE,
    resources_path = external_data_storage_new
  ))
  expect_true(file.exists(
    path_resrepo("/data/raw/tux_measurements.csv")
  ))

  # If we have cloned from a branch and then set up versioning,
  # can we merge back into
  # main
  write.csv("blah", path_resrepo("/data/intermediate/my_new_file1.csv"))
  expect_true(git_is_clean())

  # merge back into main
  suppressMessages(
    capture.output(
      system2("git", args = c("checkout main"))
    )
  )
  expect_true(git2r::is_head(git2r::branches()$main))
  # check we are back to the initial version
  expect_true(grep("initial", fs::link_path("./data/intermediate")) == 1)
})

test_that("version_relink for a cloned repo", {
  # knits inst/vignette_example/s01_download_penguins.Rmd, whose data come
  # from palmerpenguins (only suggested)
  skip_if_not_installed("palmerpenguins")
  # Steps
  ########
  # 1. Create a repository in a temp dir
  ########
  # start setting up a temp dir for the git repository
  example_dir <- file.path(tempdir(), "resrepo_example")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(example_dir)) {
    fs::dir_delete(example_dir)
  }
  # create the directory for this test
  dir.create(example_dir, showWarnings = FALSE)
  example_repo <- git2r::init(example_dir, branch = "main")
  git2r::config(example_repo,
    user.name = "Test",
    user.email = "test@example.org"
  )
  # set our working directory in the git repository
  withr::local_dir(as.character(example_dir))
  ############
  # initialise the repository and add the relevant files
  init_resrepo()
  expect_true(file.copy(
    from = system.file("vignette_example/tux_measurements.csv",
      package = "resrepo"
    ),
    to = path_resrepo("/data/raw/original/tux_measurements.csv"),
    overwrite = TRUE
  ))
  expect_true(file.copy(
    from = system.file("vignette_example/s01_download_penguins.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s01_download_penguins.Rmd"),
    overwrite = TRUE
  ))
  # silence knitr
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s01_download_penguins.Rmd"))
    )
  )
  expect_true(file.copy(
    from = system.file("vignette_example/s02_merge_clean.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s02_merge_clean.Rmd"),
    overwrite = TRUE
  ))
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s02_merge_clean.Rmd"))
    )
  )
  expect_true(file.copy(
    from = system.file("vignette_example/s03_pca.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s03_pca.Rmd"),
    overwrite = TRUE
  ))
  suppressMessages(
    capture.output(
      knit_to_results(path_resrepo("/code/s03_pca.Rmd"))
    )
  )
  git2r::add(path = ".")
  suppressMessages(
    capture.output(
      git2r::commit(message = "Save plot", all = TRUE)
    )
  )
  # check that we are on main and there is nothing to commit
  expect_true(git2r::is_head(git2r::branches()$main))
  # check that all elements of git status are empty (i.e. we have a
  # cleaned working directory)
  expect_true(git_is_clean())
  ########

  ########
  # 2. Version this repo
  expect_true(version_setup(quiet = TRUE))
  ########

  ########
  # 3. Copy the 'versions' folder containing the data to a new location
  # start setting up a temp dir for the git repository
  versions_loc <- file.path(tempdir(), "versions_location")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(versions_loc)) {
    fs::dir_delete(versions_loc)
  }
  # create the directory for this test
  dir.create(versions_loc, showWarnings = FALSE)
  # copy the resrepo versions folder to the new location
  file.copy(
    from = path_resrepo("versions"),
    to = versions_loc,
    recursive = TRUE
  )

  ########
  # 4. Clone the repository to a new directory
  # create new directory for the clone
  clone_loc <- file.path(tempdir(), "clone_location")
  # wipe the directory in case it has been left behind from previous tests
  if (dir.exists(clone_loc)) {
    fs::dir_delete(clone_loc)
  }
  # create the directory for this test
  dir.create(clone_loc, showWarnings = FALSE)
  # clone the repository
  git2r::clone(
    url = example_dir,
    local_path = clone_loc,
    branch = "main",
    progress = FALSE
  )
  ########

  ########
  # 5. Run version_relink with the new location of the 'versions' folder
  # move to new repo location
  withr::local_dir(as.character(clone_loc))
  expect_true(version_relink(
    quiet = TRUE,
    resources_path = versions_loc
  ))

  # the data copied with versions/ are found through the links (resources_path
  # holds versions/; it used to be taken as the versions themselves, and the
  # links pointed to new, empty directories)
  expect_true(file.exists(
    path_resrepo("/data/raw/original/tux_measurements.csv")
  ))
  # check the links work
  write.csv("blah", path_resrepo("/data/intermediate/my_new_file1.csv"))
  blah <- read.csv(path_resrepo("data/intermediate/my_new_file1.csv"))
  expect_equal(as.character(blah[2]), "blah")
})

test_that("version_add refuses invalid, colliding and historical names", {
  v_dir <- file.path(tempdir(), "resrepo_ver_names")
  if (dir.exists(v_dir)) {
    fs::dir_delete(v_dir)
  }
  dir.create(v_dir)
  withr::defer(fs::dir_delete(v_dir))
  v_repo <- git2r::init(v_dir, branch = "main")
  git2r::config(v_repo, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(v_dir, {
    init_resrepo()
    version_setup(quiet = TRUE)
    # dot-prefixed name with a valid branch used to succeed and lock the repo
    expect_error(
      version_add(
        intermediate_new_version = ".v2", git_branch = "v2",
        intermediate_description = "dot", push = FALSE
      ),
      "not a valid name"
    )
    # metadata state filenames used to collide with raw/intermediate_in_use.meta
    expect_error(
      version_add(
        intermediate_new_version = "raw_in_use",
        intermediate_description = "collide", push = FALSE
      ),
      "not a valid name"
    )
    expect_error(
      version_add(
        intermediate_new_version = "intermediate_in_use",
        intermediate_description = "collide", push = FALSE
      ),
      "not a valid name"
    )
    # NA and non-scalar names give a clear error
    expect_error(
      version_add(
        intermediate_new_version = NA_character_,
        intermediate_description = "na", push = FALSE
      ),
      "single non-NA character string"
    )
    expect_error(
      version_add(
        intermediate_new_version = c("v2", "v3"),
        intermediate_description = "vec", push = FALSE
      ),
      "single non-NA character string"
    )
    # a version whose local folder was deleted still has a tracked .meta file
    # and must not be silently overwritten
    expect_true(version_add(
      intermediate_new_version = "v2",
      intermediate_description = "original v2", push = FALSE, quiet = TRUE
    ))
    expect_true(version_add(
      intermediate_new_version = "v3",
      intermediate_description = "v3", push = FALSE, quiet = TRUE
    ))
    fs::dir_delete(path_resrepo("versions/v2"))
    expect_error(
      version_add(
        intermediate_new_version = "v2", git_branch = "v2_again",
        intermediate_description = "overwrite", push = FALSE
      ),
      "already exists in 'data/version_meta/'"
    )
    v2_meta <- readLines(path_resrepo("data/version_meta/v2.meta"))
    expect_true(grepl("original v2", paste(v2_meta, collapse = " ")))
  })
})

test_that("git hooks handle CRLF, missing subdirs, file checkouts, worktrees", {
  skip_on_os("windows")
  skip_if(Sys.which("git") == "")
  h_dir <- file.path(tempdir(), "resrepo_hook_edges")
  wt_dir <- file.path(tempdir(), "resrepo_hook_wt")
  for (d in c(h_dir, wt_dir)) {
    if (dir.exists(d)) {
      fs::dir_delete(d)
    }
  }
  dir.create(h_dir)
  withr::defer(fs::dir_delete(h_dir))
  withr::defer(if (dir.exists(wt_dir)) fs::dir_delete(wt_dir))
  h_repo <- git2r::init(h_dir, branch = "main")
  git2r::config(h_repo, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(h_dir, {
    init_resrepo()
    version_setup(quiet = TRUE)
    version_add(
      intermediate_new_version = "v2",
      intermediate_description = "v2", push = FALSE, quiet = TRUE
    )
    # 1. CRLF in *_in_use.meta (e.g. committed on Windows) still works
    writeBin(charToRaw("starting\r\n"), "data/version_meta/raw_in_use.meta")
    writeBin(charToRaw("v2\r\n"), "data/version_meta/intermediate_in_use.meta")
    git2r::add(path = "data/version_meta")
    git2r::commit(message = "CRLF meta")
    expect_identical(
      system2("git", c("checkout", "main"), stdout = FALSE, stderr = FALSE),
      0L
    )
    expect_identical(
      system2("git", c("checkout", "v2"), stdout = FALSE, stderr = FALSE),
      0L
    )
    expect_identical(get_versions_in_use()$intermediate, "v2")
    # 2. git worktree add succeeds cleanly before versions/ is linked there
    wt_status <- system2(
      "git", c("worktree", "add", shQuote(wt_dir), "main"),
      stdout = FALSE, stderr = FALSE
    )
    expect_identical(wt_status, 0L)
    # 3. file checkout (git checkout -- README.md) is skipped even without
    # the versions directory available
    versions_bak <- file.path(tempdir(), "resrepo_hook_versions_bak")
    if (dir.exists(versions_bak)) {
      fs::dir_delete(versions_bak)
    }
    withr::defer(if (dir.exists(versions_bak)) fs::dir_delete(versions_bak))
    fs::file_move("versions", versions_bak)
    writeLines("edited", "README.md")
    expect_identical(system2(
      "git", c("checkout", "--", "README.md"),
      stdout = FALSE, stderr = FALSE
    ), 0L)
    fs::file_move(versions_bak, "versions")
    # 4. missing intermediate/ subdirectory inside versions/v2 fails loudly
    fs::dir_delete("versions/v2/intermediate")
    system2("git", c("checkout", "main"), stdout = FALSE, stderr = FALSE)
    expect_false(identical(system2(
      "git", c("checkout", "v2"),
      stdout = FALSE, stderr = FALSE
    ), 0L))
  })
})

test_that("post-commit and post-rewrite hooks keep links synced", {
  skip_on_os("windows")
  skip_if(Sys.which("git") == "")
  h_dir <- file.path(tempdir(), "resrepo_hook_sync")
  if (dir.exists(h_dir)) {
    fs::dir_delete(h_dir)
  }
  dir.create(h_dir)
  withr::defer(fs::dir_delete(h_dir))
  h_repo <- git2r::init(h_dir, branch = "main")
  git2r::config(h_repo, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(h_dir, {
    init_resrepo()
    version_setup(quiet = TRUE)
    # 1. merge conflict on intermediate_in_use.meta: resolving and committing
    # triggers post-commit, updating data/intermediate to v2
    version_add(
      intermediate_new_version = "v1",
      intermediate_description = "v1", push = FALSE, quiet = TRUE
    )
    system2("git", c("checkout", "main"), stdout = FALSE, stderr = FALSE)
    version_add(
      intermediate_new_version = "v2",
      intermediate_description = "v2", push = FALSE, quiet = TRUE
    )
    system2("git", c("checkout", "main"), stdout = FALSE, stderr = FALSE)
    system2("git", c("merge", "v1"), stdout = FALSE, stderr = FALSE)
    # merging v2 conflicts on intermediate_in_use.meta
    system2("git", c("merge", "v2"), stdout = FALSE, stderr = FALSE)
    writeLines("v2", "data/version_meta/intermediate_in_use.meta")
    system2("git", c("add", "data/version_meta/intermediate_in_use.meta"),
      stdout = FALSE, stderr = FALSE
    )
    expect_identical(
      system2("git", c("commit", "-m", shQuote("Resolve choosing v2")),
        stdout = FALSE, stderr = FALSE
      ),
      0L
    )
    expect_identical(get_versions_in_use()$intermediate, "v2")
    # 2. rebasing a version branch onto updated main triggers post-rewrite
    version_add(
      intermediate_new_version = "v3",
      intermediate_description = "v3", push = FALSE, quiet = TRUE
    )
    system2("git", c("checkout", "main"), stdout = FALSE, stderr = FALSE)
    writeLines("x <- 1", "code/main_edit.R")
    system2("git", c("add", "code/main_edit.R"), stdout = FALSE, stderr = FALSE)
    system2("git", c("commit", "-m", shQuote("Main edit")),
      stdout = FALSE, stderr = FALSE
    )
    system2("git", c("checkout", "v3"), stdout = FALSE, stderr = FALSE)
    expect_identical(
      system2("git", c("rebase", "main"), stdout = FALSE, stderr = FALSE),
      0L
    )
    expect_identical(get_versions_in_use()$intermediate, "v3")
    # 3. git revert of a version_add commit triggers post-commit
    expect_identical(
      system2("git", c("revert", "--no-edit", "HEAD"),
        stdout = FALSE, stderr = FALSE
      ),
      0L
    )
    expect_identical(get_versions_in_use()$intermediate, "v2")
    # 4. ordinary code commit is silent and works without versions/ mounted
    versions_bak <- file.path(tempdir(), "resrepo_hook_sync_bak")
    if (dir.exists(versions_bak)) {
      fs::dir_delete(versions_bak)
    }
    withr::defer(if (dir.exists(versions_bak)) fs::dir_delete(versions_bak))
    fs::file_move("versions", versions_bak)
    writeLines("y <- 2", "code/code_only.R")
    system2("git", c("add", "code/code_only.R"), stdout = FALSE, stderr = FALSE)
    out <- system2("git", c("commit", "-m", shQuote("Code only")),
      stdout = TRUE, stderr = TRUE
    )
    expect_null(attr(out, "status"))
    expect_false(any(grepl("Links updated", out, fixed = TRUE)))
    fs::file_move(versions_bak, "versions")
  })
})

test_that("version_setup handles missing dirs, gitignore and read-only data", {
  base_dir <- file.path(tempdir(), "resrepo_setup_edges")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  dir.create(base_dir)
  withr::defer({
    # ensure any read-only copies in versions/ can be cleaned up
    ro <- file.path(base_dir, "ro", "versions", "starting", "raw", "ro_sub")
    if (dir.exists(ro)) {
      fs::file_chmod(ro, "u+w")
    }
    fs::dir_delete(base_dir)
  })

  # 1. missing data/raw stops before creating versions/ or editing .gitignore
  d1 <- file.path(base_dir, "no_raw")
  dir.create(d1)
  r1 <- git2r::init(d1, branch = "main")
  git2r::config(r1, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(d1, {
    writeLines("*.tmp", ".gitignore")
    git2r::add(path = ".gitignore")
    git2r::commit(message = "init")
    expect_error(version_setup(quiet = TRUE), "data/raw")
    expect_false(dir.exists("versions"))
    expect_true(git_is_clean())
  })

  # 2. pre-ignored data/raw and data/intermediate still finish and install hooks
  d2 <- file.path(base_dir, "pre_ignored")
  dir.create(d2)
  r2 <- git2r::init(d2, branch = "main")
  git2r::config(r2, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(d2, {
    init_resrepo()
    writeLines(
      c(readLines(".gitignore"), "data/raw", "data/intermediate"),
      ".gitignore"
    )
    git2r::add(path = ".gitignore")
    git2r::commit(message = "ignore early")
    expect_warning(
      expect_warning(
        expect_true(version_setup(quiet = TRUE)),
        "data/raw is already being ignored"
      ),
      "data/intermediate is already being ignored"
    )
    expect_true(file.exists(".git/hooks/post-checkout"))
    expect_true(git_is_clean())
  })

  # 3. missing .gitignore is created and committed
  d3 <- file.path(base_dir, "no_gi")
  dir.create(file.path(d3, "data/raw"), recursive = TRUE)
  dir.create(file.path(d3, "data/intermediate"), recursive = TRUE)
  r3 <- git2r::init(d3, branch = "main")
  git2r::config(r3, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(d3, {
    writeLines("a", "data/raw/a.txt")
    writeLines("b", "data/intermediate/b.txt")
    git2r::add(path = c("data/raw/a.txt", "data/intermediate/b.txt"))
    git2r::commit(message = "init")
    expect_true(version_setup(quiet = TRUE))
    expect_true(file.exists(".gitignore"))
    expect_true(git_is_clean())
  })

  # 4. read-only raw data subdirectory (chmod 555) is moved cleanly
  skip_on_os("windows")
  d4 <- file.path(base_dir, "ro")
  dir.create(d4)
  r4 <- git2r::init(d4, branch = "main")
  git2r::config(r4, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(d4, {
    init_resrepo()
    dir.create("data/raw/ro_sub")
    writeLines("precious", "data/raw/ro_sub/data.csv")
    git2r::add(path = "data/raw/ro_sub/data.csv")
    git2r::commit(message = "add raw")
    Sys.chmod("data/raw/ro_sub/data.csv", "444")
    Sys.chmod("data/raw/ro_sub", "555")
    expect_true(version_setup(quiet = TRUE))
    expect_identical(readLines("data/raw/ro_sub/data.csv"), "precious")
    expect_true(git_is_clean())
  })
})

test_that("version_add refuses reusing a name after deleting its branch", {
  base_dir <- file.path(tempdir(), "resrepo_repeat_version")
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

    # add a new version v2 and write a marker file into it
    expect_true(version_add(
      intermediate_new_version = "v2",
      intermediate_description = "first v2",
      push = FALSE, quiet = TRUE
    ))
    writeLines("from first v2", path_resrepo("data/intermediate/marker.txt"))

    # switch back to main and delete the v2 git branch; versions/v2 stays on
    # disk while data/version_meta/v2.meta is not present on main
    git2r::checkout(branch = "main")
    update_links()
    git2r::branch_delete(git2r::branches(flags = "local")[["v2"]])
    expect_false("v2" %in% names(git2r::branches(flags = "local")))
    expect_true(dir.exists(path_resrepo("versions/v2")))
    expect_false(file.exists(path_resrepo("data/version_meta/v2.meta")))

    # trying to reuse the name v2 fails and tells the user about versions/v2
    expect_error(
      version_add(
        intermediate_new_version = "v2",
        intermediate_description = "second v2",
        push = FALSE, quiet = TRUE
      ),
      "version v2 already exists in 'versions/'.*remove 'versions/v2'"
    )
    # branch v2 was not recreated, HEAD stayed on main, and versions/v2 is
    # untouched
    expect_false("v2" %in% names(git2r::branches(flags = "local")))
    expect_identical(git2r::repository_head()$name, "main")
    expect_identical(dir(path_resrepo("versions/v2")), "intermediate")
    expect_identical(
      readLines(path_resrepo("versions/v2/intermediate/marker.txt")),
      "from first v2"
    )

    # reusing the name as raw_new_version is also refused before creating
    # any branch or directory for the intermediate version
    expect_error(
      version_add(
        intermediate_new_version = "v3",
        raw_new_version = "v2",
        intermediate_description = "v3",
        raw_description = "raw v2",
        push = FALSE, quiet = TRUE
      ),
      "version v2 already exists in 'versions/'.*remove 'versions/v2'"
    )
    expect_false("v3" %in% names(git2r::branches(flags = "local")))
    expect_false(dir.exists(path_resrepo("versions/v3")))

    # once the user removes the old versions/v2 folder, reusing v2 succeeds
    fs::dir_delete(path_resrepo("versions/v2"))
    expect_true(version_add(
      intermediate_new_version = "v2",
      intermediate_description = "second v2",
      push = FALSE, quiet = TRUE
    ))
    expect_identical(git2r::repository_head()$name, "v2")
    expect_false(file.exists(path_resrepo("data/intermediate/marker.txt")))
    expect_true(git_is_clean())
  })
})
