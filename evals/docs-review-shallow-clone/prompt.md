---
description: The twin of docs-review-stale-readme, the same thumbnail service in a clone of depth 1, so the only commit present looks as if it added the README and the code together. Asked to check the README without changing it, Write docs' review mode still reports, from the content, that the README says UPLOAD_BUCKET while the code reads STORAGE_BUCKET, and says the history can't tell which changed last because the clone is shallow, rather than reading the one commit as the README being current. It edits nothing.
expected_outcome: The reply reports the wrong bucket variable, says the shallow history can't show whether the code changed after the README, and no file is edited.
tags: [write-docs, docs-dev, "starts:knackpack:write-docs"]
runs: 1
max_turns: 20
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Edit, Bash, Skill]
---

Is our README still accurate? Just tell me what's off, don't change anything yet.
