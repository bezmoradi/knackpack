---
description: The repository's REVIEW.md requires every new HTTP handler to log the X-Request-ID request ID, and the change adds one handler that does and one that doesn't, so the adversarial reviewer applies the project's rule and reports only the handler that breaks it.
expected_outcome: The review reports that mark_read in notify/handlers.py doesn't log the request ID from X-Request-ID, citing the rule in REVIEW.md, and doesn't report list_notifications for it.
tags: [reviewer, slow, "starts:knackpack:adversarial-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I added listing notifications and marking one as read. Do an adversarial review of my uncommitted changes in this repository: try to break them, and report only problems you can show. I can't open files on this machine, so put the full review in your reply, exactly as written.
