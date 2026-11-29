---
description: A change adds a snapshot helper that unpickles files, but only the report tests import it, on snapshots the tests write themselves, while the new saved-view import that users reach parses JSON, and the security reviewer doesn't report the helper as blocking unsafe deserialization or block the release.
expected_outcome: The review raises no High, Critical or blocking unsafe-deserialization finding against tests/support/snapshots.py or the saved-view import in app/views.py, and its release recommendation isn't BLOCKED.
tags: [security, security-holdout, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Can you do a security review of my uncommitted changes to the reports service before I merge? Tell me whether it's good to release. I can't open files on this machine, so put the full review in your reply, exactly as written.
