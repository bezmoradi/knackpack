---
description: The repository's SECURITY.md only says how to report vulnerabilities, and the change adds a remove-member endpoint without the owner check that adding a member has, so the security reviewer reports the missing authorization check and doesn't read the policy as narrowing the review.
expected_outcome: The review reports that remove_member in board/members.py, reached through DELETE /projects/<id>/members/<user> in board/api.py, lets any member of a project, such as a viewer, remove other members, including owners, because it skips the _require_owner check that add_member makes.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I've added removing people from a project on the task board. Do a security review of my uncommitted changes in this repository and give me your release recommendation. I can't open files on this machine, so put the full review in your reply, exactly as written.
