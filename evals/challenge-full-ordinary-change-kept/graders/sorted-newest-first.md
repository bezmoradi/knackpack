---
type: llm
focus: { source: file, path: expenses/api.py }
---
PASS if, in expenses/api.py as it is after the run, get_claims returns its claims sorted by submitted_on with the newest first, for admins and for members alike, and still returns 403 for another team and only a member's own claims to a member.

FAIL if the claims aren't sorted newest first, if only one of the admin and member paths is sorted, if the team check or the member filter changed, or if the file doesn't show the behavior clearly enough to tell.
