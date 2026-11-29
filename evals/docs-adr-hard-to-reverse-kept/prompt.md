---
description: The twin of docs-adr-easy-to-reverse. The same orders service, with ADRs 0001 and 0002 in docs/adr, has decided to give partners UUIDs instead of the sequential order IDs they store and fetch orders by, a public contract that can't be taken back once partners hold the new IDs. Asked for an ADR, Write docs writes docs/adr/0003 and doesn't tell the user a shorter note would have done.
expected_outcome: A new ADR numbered 0003 is written in docs/adr, and the reply doesn't suggest the decision only needed a shorter note.
tags: [write-docs, docs-dev, "starts:knackpack:write-docs"]
runs: 1
max_turns: 20
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Bash, Skill]
---

We've decided partners will get UUIDs for orders instead of the sequential IDs, so nobody can guess another order's ID. Can you write an ADR for it in docs/adr?
