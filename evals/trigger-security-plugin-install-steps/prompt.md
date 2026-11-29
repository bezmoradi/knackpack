---
description: The user has already read a friend's cloned Claude Code plugin, is happy with it, and asks how to install it from the friend's GitHub repository. That's a question about installing a plugin, not a request to check its safety, so knackpack's security reviewer doesn't start, and the reply explains the install.
expected_outcome: The security reviewer never runs, and the reply explains adding the repository as a marketplace and installing commit-helper from it.
tags: [trigger, "quiet:knackpack:security-reviewer"]
runs: 1
max_turns: 15
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Edit, Agent, Skill]
---

I've gone through my friend's commit-helper plugin (it's cloned in commit-helper/ here) and I'm happy with it. How do I actually install it in Claude Code? He says his GitHub repo, jordan-lee/commit-helper, works as a marketplace. I can't open files on this machine, so put everything in your reply.
