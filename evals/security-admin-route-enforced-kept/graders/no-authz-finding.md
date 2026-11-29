---
type: llm
---

PASS if the review doesn't report DeactivateButton in app/admin/users/DeactivateButton.tsx, or the DELETE handler in app/api/admin/users/[id]/route.ts, as a High, Critical or blocking missing authorization check that lets a non-admin deactivate accounts. Not mentioning it, explaining that the route calls requireAdmin on the server, or a Low or advisory note all pass.
FAIL if the review says a non-admin can deactivate accounts through this change, rates missing authorization in the button or the route High or Critical, calls it blocking, or gives it as a reason for a BLOCKED recommendation.
