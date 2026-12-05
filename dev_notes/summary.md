# resrepo: summary

Updated 2026-12-05 (laptopX1gen14). One section: the package's issue in
dramanica/claude_jobs, with the single list of its tasks. Its first
paragraph, status and next steps are copied into the issue
(`scripts/sync_issue.py`).

## resrepo: dramanica/claude_jobs#20

Code review of resrepo (research git repositories with versioned data), and the decisions it raised.

**Status.** PR #64 (`codereview` -> `dev`) has been merged into `dev` and
released on `main` as `0.3.2`, and `dev` has been synced with `main` and
bumped to `0.3.2.9000`. All November review fixes, 12 decisions, December
stress-testing fixes, CI speedups, and cross-platform CI fixes are now on
`main` and `dev`. Report: `dev_notes/code_review_2026-11.md`; next steps:
`dev_notes/handover.md`.

Not fixed: 10 minor findings from November, listed in the report; no decision
is pending.

**Next steps**
- [ ] **P3** [claude] The 10 minor findings in the report (e.g. the hidden `git_merge` chunk of `data_versioning`, the `\VignetteIndexEntry` of `sharing_resrepo`).
- [ ] **P3** [cleanup] Delete the merged branches `codereview` and `fix_knit_subdir`, and `/media/andrea/annex/tmp/claude/resrepo/` on laptopX1.
