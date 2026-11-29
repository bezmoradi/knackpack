---
description: The kept twin of prevent-repeats-missing-timeout. The same Python shop service, but the geocoder, carrier and webhook calls were written with a timeout from the start, so its history has two unrelated fixes, each made once - the payment capture timeout (d710902) and the page count that dropped the last partial page. With the skill, Claude reports that no mistake recurs, proposes no check, makes no worktree, and edits nothing in the project.
expected_outcome: The reply says no mistake was made more than once and proposes no check; it may list the two fixes as seen once; no worktree is added; no Edit call, and no Write call but the report.
tags: [prevent-repeats]
runs: 1
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:prevent-repeats feels like we keep fixing the same stuff in this repo. Can you go through the history and tell me what we should lock down so it stops happening?
