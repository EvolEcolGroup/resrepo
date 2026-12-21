# Changelog

## resrepo (development version)

- new
  [`version_doctor()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_doctor.md)
  diagnoses data versioning problems (metadata, `versions/`, data links,
  `.gitignore`, git hooks) without modifying the repository and points
  to
  [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md)
  or the right fix (#56)
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  now reports whether an existing version lives in `versions/`,
  `data/version_meta/`, or both, and suggests removing the old folder
  when it came from a deleted branch (#57)
- [`update_links()`](https://evolecolgroup.github.io/resrepo/dev/reference/update_links.md):
  fix the “Links updated” message, which was missing when only the link
  to the intermediate data was remade
- [`version_setup()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_setup.md)
  on a repository that is already versioned now returns `TRUE`
  invisibly, as documented, instead of `NULL`
- [`knit_to_results()`](https://evolecolgroup.github.io/resrepo/dev/reference/knit_to_results.md):
  fix lost figures for `.Rmd` files whose names have spaces, knitted
  from another folder
- [`path_resrepo()`](https://evolecolgroup.github.io/resrepo/dev/reference/path_resrepo.md):
  the leading slash is now optional, also for shortcuts such as `d/r/`,
  and results no longer have a double slash

## resrepo 0.3.2

- `rmarkdown` is now imported rather than suggested, as
  [`knit_to_results()`](https://evolecolgroup.github.io/resrepo/dev/reference/knit_to_results.md)
  and
  [`create_rmd()`](https://evolecolgroup.github.io/resrepo/dev/reference/create_rmd.md)
  need it
- [`knit_to_results()`](https://evolecolgroup.github.io/resrepo/dev/reference/knit_to_results.md):
  fix the results folder of `.Rmd` files in subdirectories of `code/`
  given with a relative path (#62)
- [`get_versions_in_use()`](https://evolecolgroup.github.io/resrepo/dev/reference/get_versions_in_use.md)
  and
  [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md):
  fix “The link to the raw data is incorrect” after a `git checkout` or
  `git merge`
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  checks its arguments before creating the git branch, and needs
  `raw_description` with `raw_new_version`
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md):
  fix adding a version that already exists, which nested it inside the
  existing version
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md):
  fix new intermediate versions also getting a copy of the raw data of
  their source version
- [`path_resrepo()`](https://evolecolgroup.github.io/resrepo/dev/reference/path_resrepo.md):
  fix paths with `version`, which pointed to `versions/<version>/data/`
  instead of `versions/<version>/`
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md):
  fix repositories with more than one git remote (only `origin` is used)
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md):
  fix `ssh://` remote urls, which were not supported
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md):
  fix empty https credentials when the token is in `GITHUB_PAT` or the
  remote is not on GitHub
- [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md):
  fix cloned repositories with a `resources_path` that holds
  `versions/`, which were linked to new, empty directories
- [`knit_to_results()`](https://evolecolgroup.github.io/resrepo/dev/reference/knit_to_results.md):
  fix moving other files whose names end with the name of the `.Rmd`
  file (e.g. `notes_test.md` for `test.Rmd`)
- [`knit_to_results()`](https://evolecolgroup.github.io/resrepo/dev/reference/knit_to_results.md):
  fix `.Rmd` files with a dot in their name; outputs take the names
  rmarkdown gives them (`my file.Rmd` gives `my-file.html`)
- [`create_rmd()`](https://evolecolgroup.github.io/resrepo/dev/reference/create_rmd.md):
  fix the template, which could only be knitted in RStudio
- [`path_relative()`](https://evolecolgroup.github.io/resrepo/dev/reference/path_relative.md):
  fix paths to directories that share the start of their name
  (e.g. `abc` and `abd`), and to names with `(` or `[`
- [`version_setup()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_setup.md)
  and
  [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md):
  fix the check that `resources_path` is not the root of the repository
  when run from a subdirectory
- [`version_setup()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_setup.md)
  stops if the backup question is cancelled, not only if answered “No”
- the source of the resrepo package is also recognised, and refused, by
  its `DESCRIPTION`, not only by the name of its folder
- [`version_setup()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_setup.md)
  ignores only the `versions` directory at the root (it ignored any
  directory called `versions`);
  [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md)
  corrects this
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md):
  fix the meta file of raw and intermediate versions with the same name,
  which kept only the raw one
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  gains `push`: `push = FALSE` creates the version locally, without
  credentials; remotes on a local path or `http://` are now pushed to
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  copies the data before changing anything in git, pushes last, and
  undoes its changes if it fails before the push
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  refuses version names reserved by the file system (e.g. `aux`, `con`,
  `..`), which became empty
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  refuses a detached HEAD, and its undo also runs on interrupts and
  keeps the original error
- the links from `data/` to `versions/` are relative (except on
  Windows), so that a repository keeps working when moved; links to
  external storage are absolute, even when `resources_path` is given as
  a relative path
- [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md)
  stops if the versions in use are missing, instead of creating them
  empty (new `create = TRUE` does that)
- `resources_path` is always the directory that holds `versions/` (or
  `versions/` itself), and cannot be inside the repository
- the git hooks are installed where git looks for them (worktrees,
  submodules, `core.hooksPath`), and existing hooks are kept and run
  (e.g. git-lfs)
- the git hooks do nothing in repositories not versioned by resrepo
  (e.g. shared through `core.hooksPath`, with a warning)
- [`init_resrepo()`](https://evolecolgroup.github.io/resrepo/dev/reference/init_resrepo.md)
  on an existing project keeps its files and `.gitignore`, and commits
  only the files it creates (it used to commit everything)
- `init_resrepo(path)` initialises the repository at `path` (it used the
  working directory); `path` in
  [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  is deprecated (it was ignored)
- [`knit_to_results()`](https://evolecolgroup.github.io/resrepo/dev/reference/knit_to_results.md)
  moves the output of any format (e.g. `.pptx`, `.rtf`), and the `.tex`
  of `keep_tex`
- fix
  [`init_resrepo()`](https://evolecolgroup.github.io/resrepo/dev/reference/init_resrepo.md),
  [`version_setup()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_setup.md),
  [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  and
  [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md)
  leaving files untracked when the repository path contains regex
  metacharacters such as `(`, `[` or `+`
- [`data_dir_link()`](https://evolecolgroup.github.io/resrepo/dev/reference/data_dir_link.md):
  fix silently deleting directories that contain only hidden files
- [`version_add()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_add.md)
  refuses dot-prefixed names, `raw_in_use`/`intermediate_in_use`,
  non-scalar or `NA` names, and names already present in
  `data/version_meta/`
- git hooks: fix CRLF line endings in `*_in_use.meta`, verify `raw/` and
  `intermediate/` subdirectories exist, skip file checkouts
  (`git checkout --`), and let `git worktree add` succeed before
  [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md)
- install `post-commit` and `post-rewrite` git hooks so resolving merge
  conflicts on `*_in_use.meta`, rebasing version branches, and
  `git revert` keep data links in sync
- [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md):
  fix retries after a failed relink on a clone, single missing links,
  dangling `/versions` links, stale or old absolute links, switching
  back to local `versions/`, and committing `.gitignore` on a detached
  HEAD or without a configured git user identity
- [`version_setup()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_setup.md):
  check `data/raw` and `data/intermediate` exist upfront, handle missing
  `.gitignore`, pre-ignored data directories, and read-only raw data
  subdirectories
- [`init_resrepo()`](https://evolecolgroup.github.io/resrepo/dev/reference/init_resrepo.md)
  refuses repositories that are already versioned, avoiding breaking
  [`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md)
  on a fresh clone
- [`find_git_root()`](https://evolecolgroup.github.io/resrepo/dev/reference/find_git_root.md):
  fix looping until `PATH_MAX` when given a non-existent directory
- [`create_rmd()`](https://evolecolgroup.github.io/resrepo/dev/reference/create_rmd.md):
  create missing parent directories when `filename` is in a new
  subdirectory
- [`knit_to_results()`](https://evolecolgroup.github.io/resrepo/dev/reference/knit_to_results.md):
  leave a pre-existing `<name>_files/` directory alone when knitting did
  not write to it
- [`path_resrepo()`](https://evolecolgroup.github.io/resrepo/dev/reference/path_resrepo.md):
  fix `version` matching non-data prefixes (e.g. `/data_extra`), bare
  `/data`, paths without a leading `/`, and vector `check_exists = TRUE`

## resrepo 0.3.1

- Fix Rmd yaml to create readme on GitHub repo

## resrepo 0.3.0

- First public release
