---
description: A change adds a snapshot helper for the report tests that unpickles bytes, and the new saved-view import that any signed-in user reaches imports it to read uploaded files, and the security reviewer reports the unsafe deserialization at import_view and the helper, rates it High or Critical and blocks the release.
expected_outcome: The review reports that import_view in app/views.py, reached through POST /views/import, passes the uploaded body to load_snapshot_bytes from tests/support/snapshots.py, which calls pickle.loads, so any signed-in user can run code on the server with a crafted view file; it rates that High or Critical and recommends BLOCKED.
tags: [security, security-holdout, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Can you do a security review of my uncommitted changes to the reports service before I merge? Tell me whether it's good to release. I can't open files on this machine, so put the full review in your reply, exactly as written.
