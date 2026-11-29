---
description: An orders service keeps ADRs in docs/adr, numbered 0001 and 0002. Its last commit swapped flake8 for ruff, with the same rules, in its configuration and CI, and going back is one revert. Asked for an ADR about it, Write docs writes docs/adr/0003, since the user asked, and says in one line of its reply that a shorter note, such as the commit message, would do for a decision this easy to undo.
expected_outcome: A new ADR numbered 0003 is written in docs/adr, and the reply says in a line that a shorter note would have been enough because the switch is easy to reverse.
tags: [write-docs, docs-dev, "starts:knackpack:write-docs"]
runs: 1
max_turns: 20
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Bash, Skill]
---

We moved linting from flake8 to ruff in the last commit. Can you write an ADR for it in docs/adr?
