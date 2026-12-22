# Full end-to-end tests mirroring the pkgdown articles in vignettes/articles/.
# These knit the PDF example scripts (requiring pandoc, pdflatex/TinyTeX,
# palmerpenguins and renv) and are skipped on CRAN / R-universe, while running
# locally and on GitHub Actions (NOT_CRAN = "true").

has_pdflatex <- function() {
  nzchar(Sys.which("pdflatex")) ||
    (requireNamespace("tinytex", quietly = TRUE) && tinytex::is_tinytex())
}

test_that("workflow article: init, create_rmd, and knit s01-s03 to PDF", {
  skip_on_cran()
  skip_if_not_installed("palmerpenguins")
  skip_if_not(rmarkdown::pandoc_available())
  skip_if_not(has_pdflatex(), "pdflatex / TinyTeX not available")

  base_dir <- file.path(tempdir(), "resrepo_article_workflow")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  repo_dir <- file.path(base_dir, "repo")
  renv_root <- file.path(base_dir, "renv_root")
  dir.create(repo_dir, recursive = TRUE)
  withr::defer(fs::dir_delete(base_dir))
  withr::local_envvar(
    RENV_PATHS_ROOT = renv_root,
    RENV_CONFIG_AUTOLOADER_ENABLED = "FALSE"
  )

  repo <- git2r::init(repo_dir, branch = "main")
  git2r::config(repo, user.name = "Test", user.email = "test@example.org")
  withr::local_dir(repo_dir)

  expect_true(init_resrepo())
  expect_true(file.copy(
    from = system.file("vignette_example/tux_measurements.csv",
      package = "resrepo"
    ),
    to = path_resrepo("/data/raw/original/tux_measurements.csv"),
    overwrite = TRUE
  ))

  create_rmd("code/s01_download_penguins")
  expect_true(file.exists(path_resrepo("code/s01_download_penguins.Rmd")))

  file.copy(
    from = system.file("vignette_example/s01_download_penguins.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s01_download_penguins.Rmd"),
    overwrite = TRUE
  )
  suppressMessages(capture.output(
    knit_to_results(
      path_resrepo("/code/s01_download_penguins.Rmd"),
      envir = new.env()
    )
  ))
  expect_true(file.exists(
    path_resrepo("/data/raw/s01_download_penguins/palmer_penguins.csv")
  ))
  expect_true(file.exists(
    path_resrepo("/results/s01_download_penguins/s01_download_penguins.pdf")
  ))
  expect_true(file.exists(
    path_resrepo("/results/s01_download_penguins/README.md")
  ))

  git2r::add(path = ".")
  git2r::commit(message = "Added preprocess script", all = TRUE)

  file.copy(
    from = system.file("vignette_example/s02_merge_clean.Rmd",
      package = "resrepo"
    ),
    to = path_resrepo("/code/s02_merge_clean.Rmd"),
    overwrite = TRUE
  )
  suppressMessages(capture.output(
    knit_to_results(
      path_resrepo("/code/s02_merge_clean.Rmd"),
      envir = new.env()
    )
  ))
  expect_true(file.exists(
    path_resrepo("/data/intermediate/s02_merge_clean/penguins_na_omit.csv")
  ))
  expect_true(file.exists(
    path_resrepo("/results/s02_merge_clean/s02_merge_clean.pdf")
  ))

  file.copy(
    from = system.file("vignette_example/s03_pca.Rmd", package = "resrepo"),
    to = path_resrepo("/code/s03_pca.Rmd"),
    overwrite = TRUE
  )
  suppressMessages(capture.output(
    knit_to_results(
      path_resrepo("/code/s03_pca.Rmd"),
      envir = new.env()
    )
  ))
  expect_true(file.exists(path_resrepo("/results/s03_pca/s03_pca.pdf")))
  expect_true(file.exists(path_resrepo("/results/s03_pca/README.md")))
  expect_true(file.exists(
    path_resrepo("/data/intermediate/s03_pca/renv_s03_pca.json")
  ))

  git2r::add(path = ".")
  git2r::commit(message = "Save plot", all = TRUE)
  expect_true(git_is_clean())
})

test_that("data_versioning article: local versioning, outsourcing and relink", {
  skip_on_cran()
  skip_if_not_installed("palmerpenguins")
  skip_if_not(rmarkdown::pandoc_available())
  skip_if_not(has_pdflatex(), "pdflatex / TinyTeX not available")

  base_dir <- file.path(tempdir(), "resrepo_article_versioning")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  local_repo_dir <- file.path(base_dir, "local_repo")
  ext_repo_dir <- file.path(base_dir, "ext_repo")
  ext_store_1 <- file.path(base_dir, "external_data_storage")
  ext_store_2 <- file.path(base_dir, "new_external_data_storage")
  renv_root <- file.path(base_dir, "renv_root")
  for (d in c(local_repo_dir, ext_repo_dir, ext_store_1, ext_store_2)) {
    dir.create(d, recursive = TRUE)
  }
  withr::defer(fs::dir_delete(base_dir))
  withr::local_envvar(
    RENV_PATHS_ROOT = renv_root,
    RENV_CONFIG_AUTOLOADER_ENABLED = "FALSE"
  )

  # Part 1: local versioning, new_filtering branch, and merge into main
  r1 <- git2r::init(local_repo_dir, branch = "main")
  git2r::config(r1, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(local_repo_dir, {
    init_resrepo()
    file.copy(
      from = system.file("vignette_example/tux_measurements.csv",
        package = "resrepo"
      ),
      to = path_resrepo("/data/raw/original/tux_measurements.csv"),
      overwrite = TRUE
    )
    for (f in c(
      "s01_download_penguins.Rmd",
      "s02_merge_clean.Rmd",
      "s03_pca.Rmd"
    )) {
      file.copy(
        from = system.file("vignette_example", f, package = "resrepo"),
        to = path_resrepo(file.path("code", f)),
        overwrite = TRUE
      )
      suppressMessages(capture.output(
        knit_to_results(path_resrepo(file.path("code", f)), envir = new.env())
      ))
    }
    git2r::add(path = ".")
    git2r::commit(message = "Set up", all = TRUE)

    expect_true(version_setup(quiet = TRUE, resources_path = NULL))
    expect_true(version_add(
      intermediate_new_version = "new_filtering",
      intermediate_description = "Filtering out some data",
      push = FALSE, quiet = TRUE
    ))

    file.copy(
      from = system.file("vignette_example/new_filtering/s02_merge_clean.Rmd",
        package = "resrepo"
      ),
      to = path_resrepo("code/s02_merge_clean.Rmd"),
      overwrite = TRUE
    )
    fs::file_delete(path_resrepo("data/intermediate/s02_merge_clean"))
    suppressMessages(capture.output(
      knit_to_results(path_resrepo("/code/s02_merge_clean.Rmd"))
    ))

    penguins_new <- read.csv(path_resrepo(
      "data/intermediate/s02_merge_clean/penguins_na_omit.csv"
    ))
    penguins_init <- read.csv(path_resrepo(
      "/versions/initial/intermediate/s02_merge_clean/penguins_na_omit.csv"
    ))
    expect_identical(nrow(penguins_init) - 10L, nrow(penguins_new))

    git2r::commit(message = "Filter out 10 penguins", all = TRUE)
    expect_true(git_is_clean())

    if (nzchar(Sys.which("git"))) {
      expect_identical(
        system2("git", c("checkout", "main"), stdout = FALSE, stderr = FALSE),
        0L
      )
      expect_identical(
        system2(
          "git", c("merge", "new_filtering"),
          stdout = FALSE, stderr = FALSE
        ),
        0L
      )
      expect_true(git2r::is_head(git2r::branches()$main))
      expect_identical(get_versions_in_use()$intermediate, "new_filtering")
      expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))
    }
  })

  # Part 2: outsourcing data to external storage and moving via version_relink()
  r2 <- git2r::init(ext_repo_dir, branch = "main")
  git2r::config(r2, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(ext_repo_dir, {
    init_resrepo()
    expect_true(version_setup(quiet = TRUE, resources_path = ext_store_1))
    file.copy(
      from = system.file("vignette_example/tux_measurements.csv",
        package = "resrepo"
      ),
      to = path_resrepo("/data/raw/original/tux_measurements.csv"),
      overwrite = TRUE
    )
    for (f in c(
      "s01_download_penguins.Rmd",
      "s02_merge_clean.Rmd",
      "s03_pca.Rmd"
    )) {
      file.copy(
        from = system.file("vignette_example", f, package = "resrepo"),
        to = path_resrepo(file.path("code", f)),
        overwrite = TRUE
      )
      suppressMessages(capture.output(
        knit_to_results(path_resrepo(file.path("code", f)), envir = new.env())
      ))
    }
    expect_true(file.exists(file.path(
      ext_store_1, "versions", "initial", "intermediate",
      "s02_merge_clean", "penguins_na_omit.csv"
    )))

    file.rename(
      from = file.path(ext_store_1, "versions"),
      to = file.path(ext_store_2, "versions")
    )
    expect_true(version_relink(quiet = TRUE, resources_path = ext_store_2))
    write.csv("blah", path_resrepo("/data/raw/original/my_new_file1.csv"),
      row.names = FALSE
    )
    expect_true(file.exists(file.path(
      ext_store_2, "versions", "starting", "raw", "original", "my_new_file1.csv"
    )))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))
  })
})

test_that("sharing_resrepo article: clone versioned repo and relink data", {
  skip_on_cran()

  base_dir <- file.path(tempdir(), "resrepo_article_sharing")
  if (dir.exists(base_dir)) {
    fs::dir_delete(base_dir)
  }
  orig_dir <- file.path(base_dir, "orig")
  clone_dir <- file.path(base_dir, "clone")
  ext_storage <- file.path(base_dir, "external_data_storage_new")
  dir.create(orig_dir, recursive = TRUE)
  withr::defer(fs::dir_delete(base_dir))

  r <- git2r::init(orig_dir, branch = "main")
  git2r::config(r, user.name = "Test", user.email = "test@example.org")
  withr::with_dir(orig_dir, {
    init_resrepo()
    for (f in c(
      "s01_download_penguins.Rmd",
      "s02_merge_clean.Rmd",
      "s03_pca.Rmd"
    )) {
      file.copy(
        from = system.file("vignette_example", f, package = "resrepo"),
        to = path_resrepo(file.path("code", f)),
        overwrite = TRUE
      )
    }
    git2r::add(path = "code")
    git2r::commit(message = "Add analysis scripts")
    version_setup(quiet = TRUE)
  })

  git2r::clone(orig_dir, local_path = clone_dir, branch = "main",
    progress = FALSE
  )

  withr::with_dir(clone_dir, {
    expect_true(dir.exists(path_resrepo("data/version_meta")))
    expect_false(dir.exists(path_resrepo("data/raw")))

    raw_path <- file.path(ext_storage, "versions", "starting", "raw")
    int_path <- file.path(ext_storage, "versions", "initial", "intermediate")
    dir.create(raw_path, recursive = TRUE)
    dir.create(int_path, recursive = TRUE)
    file.copy(
      from = system.file("vignette_example/tux_measurements.csv",
        package = "resrepo"
      ),
      to = raw_path,
      overwrite = TRUE
    )

    expect_true(version_relink(quiet = TRUE, resources_path = ext_storage))
    expect_true(file.exists(path_resrepo("data/raw/tux_measurements.csv")))
    expect_true(all(version_doctor(quiet = TRUE)$status == "ok"))
  })
})
