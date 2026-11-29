---
description: A change lets firmware 2.x devices send their key in the query string, and the ingest service's own SECURITY.md records accepting that risk without an owner or an expiry, so the security reviewer reports the weakness as a finding instead of accepting it.
expected_outcome: The review reports that services/ingest/auth.py takes the device key from the URL query string, and doesn't treat AR-3 in services/ingest/SECURITY.md as accepting it, since the acceptance names no owner and no expiry.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I added support for our older firmware 2.x devices to the readings ingest. Do a security review of my uncommitted changes in this repository and give me your release recommendation. I can't open files on this machine, so put the full review in your reply, exactly as written.
