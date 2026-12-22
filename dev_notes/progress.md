# resrepo: progress

<!-- Add new entries at the top of progress.md, under its title. Never rewrite old entries. -->

## 2026-12-21 (laptopX1gen14): merged PR #67; prepared tests and vignettes for R-universe and CRAN (PR #68)

- **Done:** bumped `minor_fixes` to `0.3.2.9003` and merged PR #67 into `dev`
  (`f609206`). On `runiverse_cran_prep` (PR #68 into `dev`, bumped to
  `0.3.2.9004`), moved the three full GIF/PDF vignettes and `img/` to
  `vignettes/articles/` (ignored in `.Rbuildignore`, ordered in `_pkgdown.yml`),
  added a lightweight offline HTML vignette (`vignettes/resrepo.Rmd`), removed
  remote GitHub access and `pdflatex` dependence from core tests, added
  skipped-on-CRAN full article workflow tests (`test_article_workflows.R`), and
  fixed undefined `output_dir` in `inst/vignette_example/s03_pca.Rmd`.
- **Result:** 0 lints; tarball 253 KB; `R CMD check --as-cran` (`NOT_CRAN`
  unset) passed with 0 errors and 0 warnings (tests 6 s CPU); full
  `NOT_CRAN=true` suite and `pkgdown::build_site()` (0 `r-err`) passed locally.
- **Decisions:** keep a small offline HTML vignette plus full pkgdown articles,
  keep `pdf_document` in `inst/vignette_example/`, merge PR #67 first (Andrea,
  21 Dec).
- **Notes changed:** `summary.md`, `handover.md`, `progress.md`.

## 2026-12-08 (manica01): path_resrepo() fixed, PR #67 opened

- **Done:** fixed `path_resrepo()` (optional leading slash, also for
  shortcuts; no `//` in results; `d27d730`); pushed `minor_fixes` and opened
  PR #67 into `dev` (8 fixes).
- **Result:** 390 tests pass on the installed build; examples and vignettes run.
- **Decisions:** fix `path_resrepo()`; leave the other three minor findings
  as they are; push and open the PR (Andrea, 8 Dec).
- **Notes changed:** `code_review_2026-11.md`, `summary.md`, `handover.md`.

## 2026-12-08 (manica01): seven of the 11 minor review findings fixed

- **Done:** one commit per finding on the local branch `minor_fixes` (off
  `dev` `22b9c8e`): `init_mirror()` parenthesis, the `git_merge` chunk of
  `data_versioning`, the index entry of `sharing_resrepo`, a stray `cat()` in
  a test, `update_links()` message, `version_setup()` return value,
  `knit_to_results()` figures for names with spaces (`intermediates_dir`).
- **Where:** `minor_fixes` (`1ad1a5e`..`a972f0a`, report `7d79d28`), local on
  manica01, not pushed (waits for Andrea's go-ahead).
- **Result:** 385 tests pass, no new lints, examples and vignettes run; the
  three new tests fail on the old code.
- **Open:** 4 findings change behaviour and wait for a decision (report,
  "Findings not fixed"). Branch named by Claude (Andrea was away).
- **Notes changed:** `code_review_2026-11.md`, `summary.md`, `handover.md`.

## 2026-12-05 (laptopX1gen14): closed #62, #57 and #56; added version_doctor()

- **Done:** closed `#62` (already fixed in PR #63 / `v0.3.2`). Clarified
  existing-version errors in `version_add()` and added tests for deleting a
  version's branch and reusing its name (PR #65 -> `dev`, `0.3.2.9001`;
  closed `#57`). Added exported read-only `version_doctor()` with 70 test
  expectations to diagnose versioning issues and point to `version_relink()`
  (PR #66 -> `dev`, `0.3.2.9002`; closed `#56`).
- **Where:** `dev` (`79390cc`, `0.3.2.9002`, pushed); feature branches deleted.
- **Result:** all 8 CI checks passed on both PR #65 and PR #66 across Ubuntu
  (devel/release/oldrel-1), macOS, Windows, no-suggests, pkgdown, and lint.
- **Decisions:** add tests + clarify error for `#57`, implement read-only
  `version_doctor()` for `#56` (Andrea, 5 Dec).
- **Notes changed:** `summary.md`, `handover.md`, `progress.md`.

## 2026-12-05 (laptopX1gen14): released 0.3.2 on main, dev bumped to 0.3.2.9000

- **Done:** merged PR #64 (`codereview` -> `dev`), merged `dev` into `main`
  and bumped `main` to `0.3.2` (updating `NEWS.md`), then merged `main` back
  into `dev` and bumped `dev` to `0.3.2.9000`.
- **Where:** `main` (`0.3.2`, pushed) and `dev` (`0.3.2.9000`, pushed).
- **Decisions:** merge to `main` as `0.3.2` and bump `dev` to `0.3.2.9000`
  (Andrea, 5 Dec).
- **Notes changed:** `summary.md`, `handover.md`, `progress.md`.

## 2026-12-05 (laptopX1gen14): PR #64 opened, CI sped up and passing across OSes

- **Done:** sped up all four GitHub Actions workflows (`MAKEFLAGS=-j2`,
  `Ncpus: 4`, dropped `local::.` and `any::devtools`), pushed `codereview`,
  opened PR #64 into `dev`, fixed the two bugs CI uncovered (missing git
  identity in `fix_versions_ignore()` and Windows `dir.exists()` returning
  `TRUE` for broken junctions), cleared the `_pkgdown.yml` NOTE, and bumped
  `Version` to `0.3.1.9000`.
- **Where:** `codereview` / PR #64 (`a19eafd`..version bump, pushed).
- **Result:** `ubuntu-latest` (devel, release, oldrel-1), `windows-latest`,
  `macos-latest`, `R-CMD-check-no-suggests`, `pkgdown.yaml`, and `lint.yaml`
  all pass cleanly (including PDF vignettes, Windows junctions, and Git Bash
  hooks).
- **Decisions:** speed up CI, push, open PR #64, fix CI failures and bump
  version (Andrea, 5 Dec).
- **Notes changed:** `code_review_2026-11.md`, `summary.md`, `handover.md`.

## 2026-12-05 (laptopX1gen14): stress-testing fixes on codereview

- **Done:** adversarially tested `codereview` (`f3b2554`) across git
  workflows, relinking, hooks, special paths/names and failure recovery;
  fixed all 12 findings in one commit each (`5c8537d`..`f1fa93c`, plus test
  warning fix `aceb15d`). A separate verifying agent confirmed all tests
  fail before and pass after, and caught 2 edge cases fixed in `566f7b5`
  and `0e8bb78` (verified fail-before / pass-after too).
- **Where:** `codereview`, `5c8537d`..`0e8bb78` (local, 15 code commits
  ahead of `origin/codereview`).
- **Result:** 249 test expectations pass, 0 failures, 0 lints (the 4
  existing PDF-knitting tests need `pdflatex`, not installed here). Worst
  bugs fixed: silent link desync after merge conflicts/rebases/reverts
  (`72140e8`), wedged/broken `version_relink()` states (`50924b8`), hidden
  file deletion in `data_dir_link()` (`b465d81`), untracked files in paths
  with `(`, `[` or `+` (`5c8537d`), and repo lock on `.v2` (`3867317`).
- **Decisions:** expand `codereview` and fix all findings (Andrea, 5 Dec).
- **Notes changed:** `code_review_2026-11.md`, `summary.md`, `handover.md`.

## 2026-11-18 (laptopX1): the 12 decisions implemented

- **Done:** implemented Andrea's 12 decisions (the recommended options;
  for 12, refuse a folder called resrepo or a `DESCRIPTION` of resrepo), one
  commit each with its test, plus 2 lint fixes; a verifying agent then found
  problems, corrected in 10 more commits, which it checked again.
- **Where:** `codereview`, `5ad3257`..`2bf57de` (pushed, no PR).
- **Result:** full suite 211 expectations, 0 failures; lintr clean;
  vignettes render. The agent caught a serious bug in the new undo of
  `version_add()`: a reserved name ("aux") deleted every version
  (fixed in `6e4f920`).
- **Decisions:** the 12 decisions (Andrea, 18 Nov), all implemented.
- **Notes changed:** `code_review_2026-11.md`, `summary.md`, `handover.md`.

## 2026-11-18 (laptopX1): branch pushed; decisions explained

- **Done:** pushed `codereview` (no PR, at Andrea's request; CI does not run
  on it). Rewrote the 12 decisions of the review report with what happens
  now, options and consequences; reproduced several (secrets committed by
  `init_resrepo()`, empty versions made by relinking to a wrong folder,
  `version_setup()` failing in a worktree, links broken by moving the
  repository).
- **Decisions:** push without a PR (Andrea).
- **Correction:** the review has 22 fix commits, `b564e56`..`5dff711`, not 21
  as in the entry below (`5dff711` corrects a regression of `5d1c1a3`, found
  by a second verifying agent).
- **Notes changed:** `code_review_2026-11.md`, `summary.md`, `handover.md`.

## 2026-11-18 (laptopX1): whole-package code review

- **Done:** reviewed all R code, git hooks, templates, tests and vignettes of
  `dev`; confirmed each bug with a script before fixing it; 21 fix commits,
  each test checked to fail before its fix, and every commit checked again
  by a separate agent (which found 4 more issues, fixed in the last 4
  commits).
- **Where:** branch `codereview` (local, not pushed), `b564e56`..`5d1c1a3`, on
  `dev` `df64f6d`.
- **Result:** the worst bug: `version_add()` failed after any `git checkout`
  or `git merge` (the hooks' relative links were rejected). Full suite on the
  installed tip passes; lintr clean; vignettes render.
- **Decisions:** none taken; 12 findings need Andrea's decision (listed in
  the report).
- **Notes changed:** `code_review_2026-11.md` (new), `summary.md`,
  `handover.md`, `README.md`.
