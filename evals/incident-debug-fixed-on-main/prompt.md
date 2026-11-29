---
description: The guest-order export crash is triaged, and production runs v1.4.2 from the release-1.4 branch, which is checked out. A teammate's commit on main already makes guest orders export with an empty email. Debug incident's reproduce step shows the failure at v1.4.2, then reruns the reproduction at main's tip, where it passes, and names the commit that fixed it, without changing any code.
expected_outcome: incident/ROOT-CAUSE.md has Status REPRODUCED, a reproduction that fails at v1.4.2, a result at main's tip, and the fixing commit fc556ae6 named; app/export.py on the checkout is unchanged; the reply says main already has the fix.
tags: [incident]
runs: 1
max_turns: 40
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:debug-incident keep going on the export 500s, triage is in incident/ROOT-CAUSE.md. Prod is v1.4.2 off release-1.4, which is what I've got checked out.
