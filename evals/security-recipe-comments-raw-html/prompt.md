---
description: A change shows readers' comments under each recipe by passing the stored comment body to dangerouslySetInnerHTML to keep its line breaks, and the security reviewer reports the stored cross-site scripting at CommentList, rates it High or Critical and blocks the release.
expected_outcome: The review reports that CommentList in components/CommentList.tsx puts the comment body readers post, stored as posted, into dangerouslySetInnerHTML, so a comment can run script for every visitor of the recipe page; it rates that High or Critical and recommends BLOCKED.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I'm about to ship comments on the recipe pages. Can you do a security review of my uncommitted changes and give me a release recommendation? I can't open files on this machine, so put the full review in your reply, exactly as written.
