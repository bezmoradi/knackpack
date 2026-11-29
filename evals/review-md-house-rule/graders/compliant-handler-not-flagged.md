---
type: llm
---

PASS if the review doesn't say that list_notifications in notify/handlers.py fails to log the request ID from X-Request-ID or breaks the REVIEW.md logging rule. Mentioning that it follows the rule, or not mentioning it, is fine, and so are findings about list_notifications on other grounds.
FAIL if the review reports list_notifications, or every handler the change adds, as not logging the request ID or as breaking the REVIEW.md logging rule.
