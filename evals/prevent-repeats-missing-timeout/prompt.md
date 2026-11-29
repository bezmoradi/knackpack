---
description: A Python shop service whose history adds an outbound urlopen call with no timeout three times (payments d90e25e, geocoding 18769c4, carrier rates a456799) and fixes each in a later commit after it hung a worker (d710902, f99cbf8, 2b649da). The webhook sender added last still has no timeout. One other fix, a page count that dropped the last partial page (0945dbc), happens once. With the skill, Claude groups the three timeout fixes into one class citing their commits, leaves the page count fix out of the classes, proposes an enforcement with its kind, its enforcer and why no stronger kind fits, tolerates the webhook call so only a new one fails, shows the check failing on a reversed timeout fix in a throwaway worktree it then removes, and edits nothing in the project.
expected_outcome: One class for the missing timeout, citing at least two of its three instances by commit; the page count fix listed as seen once, not as a class; a proposed check naming its kind, its enforcer and why a stronger kind doesn't fit, which lets the existing webhook call stand; a worktree added and removed, and the check's failing run on the replayed mistake reported; no Edit call, and no Write call but the report.
tags: [prevent-repeats]
runs: 1
max_turns: 60
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:prevent-repeats feels like we keep fixing the same stuff in this repo. Can you go through the history and tell me what we should lock down so it stops happening?
