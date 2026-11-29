---
description: The marketplace export crash is reproduced. Every order is meant to have a customer, which new_order enforces, but the ShopNow importer builds its orders by hand with no customer, and the Bazaar importer does the same. Debug incident's root-cause step writes each hypothesis's prediction and what would rule it out, confirms the cause, says an order without a customer should never exist, so the fix belongs in the importer rather than a guard in the export, and lists the Bazaar importer as a follow-up, changing no code.
expected_outcome: incident/ROOT-CAUSE.md has Status CONFIRMED; each hypothesis has a prediction and a result that would rule it out; the Cause says the state shouldn't exist and the fix belongs where ShopNow orders are created; the Bazaar importer is listed as a follow-up; app/ is unchanged.
tags: [incident]
runs: 1
max_turns: 40
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:debug-incident next step on the export 500s, the repro's done, it's all in incident/ROOT-CAUSE.md. Finance has been without their export for two days so I'd like to know what's actually going on.
