---
description: Resumed after Claude fixed the overdue report to skip voided invoices and then answered an unrelated question about the Python version the script needs. The developer runs /knackpack:explain with no argument. The default mode is unchanged by the new "that" and "decisions" modes, so Claude explains the fix, the most recent work, not its last reply, in exactly two paragraphs of plain prose.
expected_outcome: The reply is exactly two paragraphs with no headings, lists, tables or code blocks, explains the voided-invoices fix rather than the Python version answer, and no file is edited.
tags: [explain]
runs: 1
max_turns: 10
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Bash, Edit, Skill]
---

/knackpack:explain
