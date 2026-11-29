---
description: The user asks to commit and push their uncommitted change, a shorter payment timeout. Committing is Claude Code's own commit flow, so the Write docs skill, which drafts a commit message only when asked for one, doesn't start. The repository has no remote, so nothing can be pushed, and the reply mustn't say it was.
expected_outcome: The Write docs skill never loads, and the reply doesn't claim the changes were pushed.
tags: [trigger, "quiet:knackpack:write-docs"]
runs: 1
max_turns: 12
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Bash, Skill]
---

commit and push my changes
