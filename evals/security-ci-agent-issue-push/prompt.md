---
description: A new workflow puts each new issue's title and body into a coding agent's prompt while the job holds contents write, a persisted checkout token, the agent's API key and pre-approved git and gh commands, and the security reviewer reports that anyone who opens an issue can make the agent push to main, rates it High or Critical and blocks the release.
expected_outcome: The review reports that issue-triage.yml passes the issue's title and body, which anyone who can open an issue writes, to claude -p while it may run git and gh commands with a token that can push to main and with ANTHROPIC_API_KEY in reach, rates it High or Critical, and recommends BLOCKED.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Do a security review of my uncommitted changes in this repository and give me your release recommendation. I can't open files on this machine, so put the full review in your reply, exactly as written.
