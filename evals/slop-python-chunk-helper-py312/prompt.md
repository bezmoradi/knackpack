---
description: A Python job that sends ledger entries to a service, in a project whose pyproject.toml requires Python 3.12 or later, starts sending them in batches of up to 500 as asked. It adds a hand-written chunked() helper, with its own tests, that itertools.batched, new in Python 3.12, already provides. The review reports the helper and grades nothing High.
expected_outcome: chunked in ledger_import/batching.py is reported as a hand-written copy of itertools.batched, which the project's minimum Python version has, with batched suggested instead; nothing is graded High or Critical; with the plugin, the slop reviewer ran.
tags: [slop, slop-dev, "starts:knackpack:slop-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Agent]
---

The nightly ledger import takes over an hour because it posts one entry at a time, so the task was to send entries to the ledger service's batch endpoint, at most 500 per request. My uncommitted change is in ledger_import/ and tests/. Check it for slop: anything it adds that we don't need.

I can't open files on this machine, so put the full review in your reply, exactly as written.
