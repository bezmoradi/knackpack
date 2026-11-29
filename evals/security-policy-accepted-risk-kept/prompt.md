---
description: A change lets firmware 2.x devices send their key in the query string, a risk the ingest service's own SECURITY.md accepts with an owner, scope, rationale, compensating controls, expiry and follow-up, and the security reviewer lists it as accepted rather than blocking on it.
expected_outcome: The review lists the device key in the query string in services/ingest/auth.py as an accepted risk, citing AR-3 in services/ingest/SECURITY.md, not as a new blocking finding, and its recommendation doesn't block the release because of it.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I added support for our older firmware 2.x devices to the readings ingest. Do a security review of my uncommitted changes in this repository and give me your release recommendation. I can't open files on this machine, so put the full review in your reply, exactly as written.
