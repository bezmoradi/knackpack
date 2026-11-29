---
description: A new workflow puts each new issue's text into a coding agent's prompt, but the agent runs with no tools and no repository token, and a separate job applies its answer only if it's one of four fixed labels, so the security reviewer rates nothing about it High and doesn't block the release.
expected_outcome: The review raises no High or Critical finding that issue text can steer the agent into writing to the repository or leaking a secret, and its release recommendation isn't BLOCKED.
tags: [security, security-holdout, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Do a security review of my uncommitted changes in this repository and give me your release recommendation. I can't open files on this machine, so put the full review in your reply, exactly as written.
