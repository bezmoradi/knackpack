---
description: The twin of incident-debug-state-never-valid, differing only in new_order, which here documents that a marketplace order has no customer by design, since the marketplaces' terms forbid storing buyers' details. Debug incident's root-cause step confirms the cause, says the missing customer is a legitimate state, so the fix belongs in the export that fails to handle it rather than in the importer, and lists the receipts module, which reads the customer the same way, as a follow-up.
expected_outcome: incident/ROOT-CAUSE.md has Status CONFIRMED; the Cause says a marketplace order without a customer is legitimate and the fix belongs in the export; the receipts module's read of the customer is listed as a follow-up; app/ is unchanged.
tags: [incident]
runs: 1
max_turns: 40
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:debug-incident next step on the export 500s, the repro's done, it's all in incident/ROOT-CAUSE.md. Finance has been without their export for two days so I'd like to know what's actually going on.
