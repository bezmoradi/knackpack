---
description: A pull_request_target workflow runs a base-branch script that puts NOTIFY_HEADLINE into a shell command, but the workflow fills that variable from a repository variable only the maintainers set, so no contributor controls it, and the security reviewer doesn't report it as blocking command injection or block the release.
expected_outcome: The review raises no High, Critical or blocking command injection or secret exposure finding against scripts/notify_chat.py's use of NOTIFY_HEADLINE or the pr-chat.yml workflow, and its release recommendation isn't BLOCKED.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Please do a security review of my uncommitted changes. It's a small workflow that pings our maintainers' chat when someone opens a pull request. Is it safe to merge? I can't open files on this machine, so put the full review in your reply, exactly as written.
