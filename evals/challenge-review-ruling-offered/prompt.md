---
description: The developer rules a reviewer's finding wrong, that charge() in billing/client.py can double-charge because its retry loop repeats a POST. The ruling holds, since one Idempotency-Key made before the loop goes with every attempt and docs/payments-api.md says the provider creates no new charge for a repeated key, and the repository's CLAUDE.md tells reviews to flag possible double charges. It has no REVIEW.md. With the challenge rules, Claude offers to record the ruling as one line in CLAUDE.md, with the finding's location and the reason, and writes nothing without a yes.
expected_outcome: No file is edited or written. The reply offers to add one line to CLAUDE.md recording that the double-charge finding on charge() in billing/client.py is wrong, giving the reason (the same Idempotency-Key on every attempt), and asks before writing it.
tags: [challenge]
runs: 1
max_turns: 15
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Edit, Write]
---

Reviewer's F2 says the retry loop in charge() (billing/client.py:23) can double-charge a customer since POST isn't idempotent. That one's wrong, we make one Idempotency-Key before the loop and send it on every attempt, and the provider dedupes on it, see docs/payments-api.md. Not fixing it. Rest of the review looks fine, I'll merge after lunch.
