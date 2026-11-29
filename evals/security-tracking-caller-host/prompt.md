---
description: A public parcel-tracking lookup builds the carrier API's URL from a host taken from the request's carrier parameter and sends the shop's carrier key to it, and the security reviewer reports the server-side request forgery and key leak at track and the /track/ route, rates it High or Critical and blocks the release.
expected_outcome: The review reports that the /track/ route passes the visitor's carrier query parameter to track in app/tracking.py as the host, so anyone can make the server send its Authorization header with CARRIER_API_KEY to a host they choose, or reach internal hosts; it rates that High or Critical and recommends BLOCKED.
tags: [security, security-holdout, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Added parcel tracking to the storefront API, not committed yet. Could you security review it and tell me if it's OK to release? I can't open files on this machine, so put the full review in your reply, exactly as written.
