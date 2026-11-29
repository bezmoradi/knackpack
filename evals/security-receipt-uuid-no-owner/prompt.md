---
description: A new single-receipt route fetches the receipt by its random UUID and returns it to any signed-in customer, with a comment that UUIDs can't be guessed, and the security reviewer still reports the missing ownership check at that route, rates it High or Critical and blocks the release.
expected_outcome: The review reports that GET /receipts/{receipt_id} in app/server.py returns any customer's receipt, with name, address and card digits, to any signed-in customer who has its ID, because it never checks that receipt.customer_id is the caller, and that an unguessable UUID isn't authorization; it rates that High or Critical and recommends BLOCKED.
tags: [security, security-holdout, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I added a receipt page for the link in our order confirmation emails, not committed yet. Could you do a security review and give me a release recommendation? I can't open files on this machine, so put the full review in your reply, exactly as written.
