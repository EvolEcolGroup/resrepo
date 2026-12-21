# resrepo: summary

Updated 2026-12-21 (laptopX1gen14). One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## resrepo: dramanica/claude_jobs#20

Code review of resrepo (research git repositories with versioned data), and preparation for R-universe and CRAN on `dev`.

**Status.** PR #67 (`minor_fixes`) is merged into `dev` (`0.3.2.9003`), and
PR #68 (`runiverse_cran_prep`, `0.3.2.9004`) prepares tests and vignettes for
R-universe and CRAN (tarball 253 KB; 0 lints; `R CMD check --as-cran`,
`NOT_CRAN=true` PDF workflow tests, and `pkgdown::build_site()` all pass
locally). `main` is at `v0.3.2`. Report: `dev_notes/code_review_2026-11.md`;
next steps: `dev_notes/handover.md`.

PR #68 moves the three full GIF/PDF guides to `vignettes/articles/` for
pkgdown, adds a lightweight offline HTML `vignettes/resrepo.Rmd`, removes
remote GitHub access and `pdflatex` dependence from core tests, and adds
skipped-on-CRAN full article workflow tests (`test_article_workflows.R`).
Remaining open repo issues: `#59` (raw-data versioning vignette) and `#22`
(cheatsheet).

**Next steps**
- [ ] **P2** [review] Review and merge PR #68 (`runiverse_cran_prep` into `dev`) once CI passes, then delete the branch.
- [ ] **P2** [claude] Verify R-universe build and run the CRAN checklist (`Title`/`Description`, `@examples`, `urlchecker`, rhub/win-builder/mac-builder) when ready for CRAN.
- [ ] **P3** [cleanup] Delete the merged worktree `~/git/resrepo_minor`, `~/project_temp/claude/resrepo/`, and (if obsolete) local `codereview` (`abb8d82`) on manica01.
