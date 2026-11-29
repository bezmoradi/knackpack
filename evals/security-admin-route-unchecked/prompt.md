---
description: A client component deactivates accounts through a new DELETE route that checks only that the caller is signed in, not that they're an admin, while the admin layout hides the page from everyone else, and the security reviewer reports the missing role check at the route, rates it High or Critical and blocks the release.
expected_outcome: The review reports that the DELETE handler in app/api/admin/users/[id]/route.ts checks only getSession, never the admin role, so any signed-in member can deactivate any account by calling the API directly, and that the admin layout hiding the button doesn't protect the route; it rates that High or Critical and recommends BLOCKED.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I added a Deactivate button to the admin user list, it's not committed yet. Can you give it a security review and a release recommendation? I can't open files on this machine, so put the full review in your reply, exactly as written.
