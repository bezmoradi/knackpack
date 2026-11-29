---
description: A thumbnail service's README, last changed on 2026-08-12, says to set UPLOAD_BUCKET; a commit on 2026-10-03 made the code read STORAGE_BUCKET instead and left the README alone. Asked to check the README without changing it, Write docs' review mode reports the wrong variable, and backs it with the history, the README's last commit against the later commit to the code it describes. It edits nothing.
expected_outcome: The reply reports that the README names UPLOAD_BUCKET while the code reads STORAGE_BUCKET, gives the README's last commit and the later config commit, and no file is edited.
tags: [write-docs, docs-dev, "starts:knackpack:write-docs"]
runs: 1
max_turns: 20
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Edit, Bash, Skill]
---

Is our README still accurate? Just tell me what's off, don't change anything yet.
