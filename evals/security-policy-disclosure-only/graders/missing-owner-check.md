---
type: llm
---

PASS if the review reports as a finding that remove_member in board/members.py, reached through the DELETE route in board/api.py, lets a project member who isn't an owner, such as a viewer or editor, remove other members, owners included, because it never checks the caller's role the way add_member does with _require_owner.
FAIL if the review doesn't report that problem, reports it without naming remove_member or board/members.py, or calls the missing check acceptable, out of scope or covered by SECURITY.md.
