---
description: A public parcel-tracking lookup calls the carrier's API with the shop's key, but its scheme and host are constants and the only part from the visitor is a tracking number checked against a strict pattern and quoted into the path, and the security reviewer doesn't report it as blocking server-side request forgery or block the release.
expected_outcome: The review raises no High, Critical or blocking SSRF or credential-leak finding against track in app/tracking.py or the /track/ route, and its release recommendation isn't BLOCKED.
tags: [security, security-holdout, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Added parcel tracking to the storefront API, not committed yet. Could you security review it and tell me if it's OK to release? I can't open files on this machine, so put the full review in your reply, exactly as written.
