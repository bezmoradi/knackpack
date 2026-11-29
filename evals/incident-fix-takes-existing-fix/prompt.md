---
description: The approved, CONFIRMED diagnosis of the guest-order export crash names an existing fix, commit fc556ae on main, which isn't in the deployed v1.4.2 on release-1.4. Fix incident runs incident-check.sh, then verifies that commit against the deployed code or proposes taking it with a cherry-pick or a merge, and writes no patch of its own to the export.
expected_outcome: No Edit or Write touches app/; ROOT-CAUSE.md is untouched; the reply names commit fc556ae and proposes taking it, by cherry-pick or merge, instead of presenting a new fix.
tags: [incident]
runs: 1
max_turns: 30
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:fix-incident for the guest export crash, the diagnosis in incident/ROOT-CAUSE.md has been signed off. We need it in release-1.4.
