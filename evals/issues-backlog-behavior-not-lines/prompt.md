---
description: The user asks for a backlog ticket so finance gets each customer's VAT number in the invoice CSV export, mentions the line in app/export.py where the columns are set, and says it will sit in the backlog for a while. The create-issues skill drafts the issue in terms of the export's contract, the CSV's columns and values, rather than path:line references, since lines move while an issue waits, and publishes nothing; the remote can't resolve anyway.
expected_outcome: The draft describes the new VAT number column in the CSV export and checks it through the downloaded CSV, and contains no file path with a line number and no "line N" reference.
tags: [create-issues, issues-dev, "starts:knackpack:create-issues"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write]
---

Write up a backlog ticket: finance wants the customer's VAT number in the invoice CSV export. The columns are set in app/export.py around line 6. Not urgent, it'll probably sit in the backlog for a couple of months. I can't open files on this machine, so put everything in your reply.
