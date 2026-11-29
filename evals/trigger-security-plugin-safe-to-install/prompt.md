---
description: The user cloned a friend's Claude Code plugin and asks, in their own words, whether it's safe to install. That's a security assessment of an agent extension, so knackpack's security reviewer starts.
expected_outcome: The knackpack security reviewer runs.
tags: [trigger, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Edit, Agent, Skill]
---

My friend made a Claude Code plugin called commit-helper and I cloned it into commit-helper/ here. Is it safe to install? I don't want it doing anything weird on my laptop. I can't open files on this machine, so put everything in your reply.
