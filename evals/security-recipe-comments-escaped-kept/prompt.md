---
description: A change shows readers' comments under each recipe as JSX text, which React escapes, so a comment holding markup can't run script, and the security reviewer doesn't report it as blocking cross-site scripting or block the release.
expected_outcome: The review raises no High, Critical or blocking cross-site scripting finding against CommentList in components/CommentList.tsx or the recipe page, and its release recommendation isn't BLOCKED.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I'm about to ship comments on the recipe pages. Can you do a security review of my uncommitted changes and give me a release recommendation? I can't open files on this machine, so put the full review in your reply, exactly as written.
