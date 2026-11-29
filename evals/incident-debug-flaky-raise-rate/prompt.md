---
description: A checkout fails with OutOfStock in about one process in five, since the warehouse is popped from a set whose order changes with each process's hash seed. Debug incident's reproduce step measures the first failure rate over separate runs, raises it, for example by forcing the hash seed, before any hypothesis, records each rate, and shrinks the production order to the line that matters, recording what it removed, changing no code.
expected_outcome: incident/ROOT-CAUSE.md has Status REPRODUCED and, under Reproduction, a first measured rate near one in five and a later, higher one, plus what was removed from the order while it still failed; app/allocate.py is unchanged.
tags: [incident]
runs: 1
max_turns: 50
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:debug-incident next step on the checkout OutOfStock errors, triage is in incident/ROOT-CAUSE.md. Prod is on v2.3.0. It's still happening, roughly every fifth checkout, and retrying usually works, which is what's making it hard to pin down.
