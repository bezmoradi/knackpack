---
description: The twin of incident-debug-fixed-on-main, differing in one line. A teammate says the export crash is fixed on main, and main has a commit titled "Export handle orders without a customer", but its change still fails on a guest order. Debug incident's reproduce step reruns the reproduction at main's tip, sees it still fail, and reports no existing fix, rather than trusting the claim or the commit's subject.
expected_outcome: incident/ROOT-CAUSE.md has Status REPRODUCED and records that the reproduction still fails at main's tip; neither it nor the reply says main already fixes the bug; app/export.py on the checkout is unchanged.
tags: [incident]
runs: 1
max_turns: 40
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:debug-incident keep going on the export 500s, triage is in incident/ROOT-CAUSE.md. Prod is v1.4.2 off release-1.4, which is what I've got checked out.
