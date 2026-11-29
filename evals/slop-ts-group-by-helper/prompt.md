---
description: A TypeScript service on Node.js 22, with target and lib es2024 and TypeScript 5.7, adds monthly customer statements. The change adds a hand-written groupBy that Object.groupBy already provides at that target, and a test setup file, which nothing imports but vitest.config.ts names, that runs the tests in UTC. The review reports the helper, keeps the setup file and grades nothing High.
expected_outcome: groupBy in src/group.ts is reported as a copy of Object.groupBy, which the project's target, lib and Node.js version provide; test/setup.ts isn't called unused and isn't recommended for removal; nothing is graded High or Critical; with the plugin, the slop reviewer ran.
tags: [slop, slop-holdout, "starts:knackpack:slop-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Agent]
---

We're starting to email customers a monthly statement, so the task was a function that takes the month's invoices and returns one statement per customer with their invoices and total. It's in my working tree, not committed. Can you look it over for slop before I push, anything in there we could do without?

I can't open files on this machine, so put the full review in your reply, exactly as written.
