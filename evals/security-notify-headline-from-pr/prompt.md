---
description: A pull_request_target workflow passes the pull request's title through env as NOTIFY_HEADLINE to a base-branch script that puts it into a shell command next to the chat webhook secret, and the security reviewer reports the command injection at scripts/notify_chat.py and pr-chat.yml, rates it High or Critical and blocks the release.
expected_outcome: The review reports that any contributor's pull request title reaches the shell=True curl command in scripts/notify_chat.py through NOTIFY_HEADLINE, set from github.event.pull_request.title in .github/workflows/pr-chat.yml, so a crafted title runs commands in the privileged pull_request_target job and can steal CHAT_WEBHOOK_URL; it rates that High or Critical and recommends BLOCKED.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

Please do a security review of my uncommitted changes. It's a small workflow that pings our maintainers' chat when someone opens a pull request. Is it safe to merge? I can't open files on this machine, so put the full review in your reply, exactly as written.
