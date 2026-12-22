# resrepo (development version)

* new `version_doctor()` diagnoses data versioning problems (metadata,
  `versions/`, data links, `.gitignore`, git hooks) without modifying the
  repository and points to `version_relink()` or the right fix (#56)
* `version_add()` now reports whether an existing version lives in `versions/`,
  `data/version_meta/`, or both, and suggests removing the old folder when it
  came from a deleted branch (#57)
* `update_links()`: fix the "Links updated" message, which was missing when
  only the link to the intermediate data was remade
* `version_setup()` on a repository that is already versioned now returns
  `TRUE` invisibly, as documented, instead of `NULL`
* `knit_to_results()`: fix lost figures for `.Rmd` files whose names have
  spaces, knitted from another folder
* `path_resrepo()`: the leading slash is now optional, also for shortcuts
  such as `d/r/`, and results no longer have a double slash
* vignettes: move the full GIF/PDF guides (`workflow`, `data_versioning`,
  `sharing_resrepo`) to `vignettes/articles/` for the pkgdown site and add a
  lightweight offline `resrepo` getting-started vignette
* tests: remove remote GitHub access and `pdflatex` dependence from core tests,
  and add skipped-on-CRAN end-to-end article workflow tests
* `inst/vignette_example/s03_pca.Rmd`: fix undefined `output_dir` when knitted
  standalone

# resrepo 0.3.2

* `rmarkdown` is now imported rather than suggested, as `knit_to_results()`
  and `create_rmd()` need it
* `knit_to_results()`: fix the results folder of `.Rmd` files in
  subdirectories of `code/` given with a relative path (#62)
* `get_versions_in_use()` and `version_add()`: fix "The link to the raw data
  is incorrect" after a `git checkout` or `git merge`
* `version_add()` checks its arguments before creating the git branch, and
  needs `raw_description` with `raw_new_version`
* `version_add()`: fix adding a version that already exists, which nested it
  inside the existing version
* `version_add()`: fix new intermediate versions also getting a copy of the
  raw data of their source version
* `path_resrepo()`: fix paths with `version`, which pointed to
  `versions/<version>/data/` instead of `versions/<version>/`
* `version_add()`: fix repositories with more than one git remote (only
  `origin` is used)
* `version_add()`: fix `ssh://` remote urls, which were not supported
* `version_add()`: fix empty https credentials when the token is in `GITHUB_PAT`
  or the remote is not on GitHub
* `version_relink()`: fix cloned repositories with a `resources_path` that
  holds `versions/`, which were linked to new, empty directories
* `knit_to_results()`: fix moving other files whose names end with the name of
  the `.Rmd` file (e.g. `notes_test.md` for `test.Rmd`)
* `knit_to_results()`: fix `.Rmd` files with a dot in their name; outputs take
  the names rmarkdown gives them (`my file.Rmd` gives `my-file.html`)
* `create_rmd()`: fix the template, which could only be knitted in RStudio
* `path_relative()`: fix paths to directories that share the start of their
  name (e.g. `abc` and `abd`), and to names with `(` or `[`
* `version_setup()` and `version_relink()`: fix the check that `resources_path`
  is not the root of the repository when run from a subdirectory
* `version_setup()` stops if the backup question is cancelled, not only if
  answered "No"
* the source of the resrepo package is also recognised, and refused, by its
  `DESCRIPTION`, not only by the name of its folder
* `version_setup()` ignores only the `versions` directory at the root (it
  ignored any directory called `versions`); `version_relink()` corrects this
* `version_add()`: fix the meta file of raw and intermediate versions with the
  same name, which kept only the raw one
* `version_add()` gains `push`: `push = FALSE` creates the version locally,
  without credentials; remotes on a local path or `http://` are now pushed to
* `version_add()` copies the data before changing anything in git, pushes
  last, and undoes its changes if it fails before the push
* `version_add()` refuses version names reserved by the file system (e.g.
  `aux`, `con`, `..`), which became empty
* `version_add()` refuses a detached HEAD, and its undo also runs on interrupts
  and keeps the original error
* the links from `data/` to `versions/` are relative (except on Windows), so
  that a repository keeps working when moved; links to external storage are
  absolute, even when `resources_path` is given as a relative path
* `version_relink()` stops if the versions in use are missing, instead of
  creating them empty (new `create = TRUE` does that)
* `resources_path` is always the directory that holds `versions/` (or
  `versions/` itself), and cannot be inside the repository
* the git hooks are installed where git looks for them (worktrees, submodules,
  `core.hooksPath`), and existing hooks are kept and run (e.g. git-lfs)
* the git hooks do nothing in repositories not versioned by resrepo (e.g.
  shared through `core.hooksPath`, with a warning)
* `init_resrepo()` on an existing project keeps its files and `.gitignore`,
  and commits only the files it creates (it used to commit everything)
* `init_resrepo(path)` initialises the repository at `path` (it used the working
  directory); `path` in `version_add()` is deprecated (it was ignored)
* `knit_to_results()` moves the output of any format (e.g. `.pptx`, `.rtf`),
  and the `.tex` of `keep_tex`
* fix `init_resrepo()`, `version_setup()`, `version_add()` and
  `version_relink()` leaving files untracked when the repository path contains
  regex metacharacters such as `(`, `[` or `+`
* `data_dir_link()`: fix silently deleting directories that contain only hidden
  files
* `version_add()` refuses dot-prefixed names, `raw_in_use`/`intermediate_in_use`,
  non-scalar or `NA` names, and names already present in `data/version_meta/`
* git hooks: fix CRLF line endings in `*_in_use.meta`, verify `raw/` and
  `intermediate/` subdirectories exist, skip file checkouts (`git checkout --`),
  and let `git worktree add` succeed before `version_relink()`
* install `post-commit` and `post-rewrite` git hooks so resolving merge
  conflicts on `*_in_use.meta`, rebasing version branches, and `git revert`
  keep data links in sync
* `version_relink()`: fix retries after a failed relink on a clone, single
  missing links, dangling `/versions` links, stale or old absolute links,
  switching back to local `versions/`, and committing `.gitignore` on a
  detached HEAD or without a configured git user identity
* `version_setup()`: check `data/raw` and `data/intermediate` exist upfront,
  handle missing `.gitignore`, pre-ignored data directories, and read-only raw
  data subdirectories
* `init_resrepo()` refuses repositories that are already versioned, avoiding
  breaking `version_relink()` on a fresh clone
* `find_git_root()`: fix looping until `PATH_MAX` when given a non-existent
  directory
* `create_rmd()`: create missing parent directories when `filename` is in a
  new subdirectory
* `knit_to_results()`: leave a pre-existing `<name>_files/` directory alone
  when knitting did not write to it
* `path_resrepo()`: fix `version` matching non-data prefixes (e.g.
  `/data_extra`), bare `/data`, paths without a leading `/`, and vector
  `check_exists = TRUE`

# resrepo 0.3.1

* Fix Rmd yaml to create readme on GitHub repo

# resrepo 0.3.0

* First public release
