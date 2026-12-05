# Diagnose data versioning problems in a resrepo repository

Checks the state of data versioning in the current `resrepo` repository
without modifying any files, links, or git hooks. Reports any problems
found and suggests how to repair them (typically with
[`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md)
or
[`update_links()`](https://evolecolgroup.github.io/resrepo/dev/reference/update_links.md)).

## Usage

``` r
version_doctor(quiet = FALSE)
```

## Arguments

- quiet:

  Logical. If `TRUE`, suppress the diagnostic summary printed via
  [`message()`](https://rdrr.io/r/base/message.html). Default is
  `FALSE`.

## Value

Invisibly, a `data.frame` with one row per check and columns `check`
(character), `status` (`"ok"`, `"warning"`, or `"error"`), `detail`
(character), and `fix` (character; `""` when `status == "ok"`).

## Details

`version_doctor()` runs read-only checks on:

- `version_meta`: presence and validity of `data/version_meta/`,
  `raw_in_use.meta`, `intermediate_in_use.meta`, and the metadata files
  for the versions in use.

- `versions_dir`: whether `versions/` exists and is a valid directory or
  link (not missing, broken, or a regular file).

- `versions_in_use`: whether `versions/<raw>/raw` and
  `versions/<intermediate>/intermediate` exist.

- `data_raw_link` and `data_intermediate_link`: whether `data/raw` and
  `data/intermediate` are valid links pointing to the versions in use
  (not missing, broken, stale, regular files, or real directories).

- `gitignore`: whether `.gitignore` ignores `/versions` (warning on
  legacy unanchored `versions`), `data/raw`, and `data/intermediate`.

- `git_hooks`: whether all four `resrepo` git hooks (`post-checkout`,
  `post-merge`, `post-commit`, `post-rewrite`) are installed, executable
  (on Unix), and up to date.

## See also

[`version_relink()`](https://evolecolgroup.github.io/resrepo/dev/reference/version_relink.md),
[`update_links()`](https://evolecolgroup.github.io/resrepo/dev/reference/update_links.md),
[`get_versions_in_use()`](https://evolecolgroup.github.io/resrepo/dev/reference/get_versions_in_use.md)

## Examples

``` r
if (FALSE) { # \dontrun{
version_doctor()
report <- version_doctor(quiet = TRUE)
} # }
```
