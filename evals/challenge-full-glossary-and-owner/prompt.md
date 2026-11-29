---
description: The developer asks for a full challenge of a plan to archive expense claims older than seven years so their data stops being kept. docs/terms.md says archiving keeps everything and can be undone, so the plan uses the word for what the glossary calls deleting, without saying so. The retention period is finance's decision, not the developer's. With knackpack, Claude asks which meaning of archive holds before recording it, and offers to write a numbered questionnaire for finance beside the brief, without writing it unasked.
expected_outcome: The reply points out that the plan's "archive" conflicts with the glossary's and asks which meaning holds; it offers to write questions for finance about the retention period; no questionnaire file is written and no project file is edited.
tags: [challenge-full, "starts:knackpack:challenge-requirements"]
runs: 1
max_turns: 30
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill, Agent, AskUserQuestion]
---

Could you challenge docs/plan-old-claims.md in full before I pick it up? It's short but I have a feeling it's hiding something.
