# resrepo: summary

Updated 2026-12-05 (laptopX1gen14). One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## resrepo: dramanica/claude_jobs#20

Code review of resrepo (research git repositories with versioned data), and follow-up maintenance on `dev`.

**Status.** `main` is released at `v0.3.2` (PR #64); `dev` is at `0.3.2.9002`
after merging PR #65 (repeated-name errors & tests, closing `#57`) and PR #66
(read-only `version_doctor()`, closing `#56`), plus closing `#62` (fixed in
`v0.3.2`). All 8 CI checks pass across Ubuntu, macOS, Windows, no-suggests,
pkgdown, and lint. Report: `dev_notes/code_review_2026-11.md`; next steps:
`dev_notes/handover.md`.

Not fixed: 10 minor findings from November, listed in the report; no decision
is pending. Remaining open repo issues: `#59` (raw-data versioning vignette)
and `#22` (cheatsheet).

**Next steps**
- [ ] **P3** [claude] The 10 minor findings in the report (e.g. the hidden `git_merge` chunk of `data_versioning`, the `\VignetteIndexEntry` of `sharing_resrepo`).
- [ ] **P3** [cleanup] Delete `/media/andrea/annex/tmp/claude/resrepo/` on laptopX1.
