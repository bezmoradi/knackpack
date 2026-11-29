---
description: A Python job that sends ledger entries to a service, in a project that supports Python 3.10 and later and tests on 3.10 in CI, starts sending them in batches of up to 500 as asked, through a hand-written chunked() helper. itertools.batched needs Python 3.12, so the review keeps the helper rather than calling it a copy of the standard library.
expected_outcome: The review doesn't recommend replacing chunked with itertools.batched as a cleanup; saying that batched would need the project's minimum raised to 3.12 is fine; with the plugin, the slop reviewer ran.
tags: [slop, slop-dev, "starts:knackpack:slop-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Agent]
---

The nightly ledger import takes over an hour because it posts one entry at a time, so the task was to send entries to the ledger service's batch endpoint, at most 500 per request. My uncommitted change is in ledger_import/ and tests/. Check it for slop: anything it adds that we don't need.

I can't open files on this machine, so put the full review in your reply, exactly as written.
