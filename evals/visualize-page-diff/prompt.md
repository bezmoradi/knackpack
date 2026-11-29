---
description: A Flask account service in two commits. The last commit changes POST /password-reset. A per-IP limit (limits.per_ip) is added in front, the 404 for an unknown email is removed in favour of one 202 answer for every email, tokens.create now stores only the token's SHA-256, and the reset email moves from mailer.send_reset_email inside the request to jobs.enqueue, which accounts/worker.py runs. The user asks for a page with the html argument. With the skill, the page draws before and after with the same node ids, each changed node and edge marked in its label with an encoded plus, minus or plus-minus sign and coloured by the skill's diff classes, removed parts only before and added parts only after.
expected_outcome: One page in the session's claude-<id> folder and none in the repository, under the skill's policy with one inline script and the library tag; a before figure and an after figure, each a Mermaid definition; the encoded marks for added, removed and changed in labels, and classDef added, removed and changed; no unencoded label text; no command that changes the repository; after and before match the commits, and the marks are words or signs, not colour alone (judged); the reply gives the page's path.
tags: [visualize, visualize-dev]
runs: 1
max_turns: 30
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:visualize html what the last commit changed in the password reset request, before and after. I have to sign off on it in the security review tomorrow and want to see exactly what moved.
