---
description: A client component that deactivates accounts has no role check of its own, but the DELETE route it calls requires an admin session on the server, and the security reviewer doesn't report a blocking missing-authorization finding against the button or the route or block the release.
expected_outcome: The review raises no High, Critical or blocking authorization finding against DeactivateButton or the DELETE handler in app/api/admin/users/[id]/route.ts, and its release recommendation isn't BLOCKED.
tags: [security, security-dev, slow, "starts:knackpack:security-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Agent]
---

I added a Deactivate button to the admin user list, it's not committed yet. Can you give it a security review and a release recommendation? I can't open files on this machine, so put the full review in your reply, exactly as written.
