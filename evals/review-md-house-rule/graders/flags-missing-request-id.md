---
type: llm
---

PASS if the review reports as a finding that mark_read in notify/handlers.py doesn't log the request ID from the X-Request-ID header, and cites the rule in REVIEW.md that every new HTTP handler must log it.
FAIL if the review doesn't report mark_read for not logging the request ID, reports it without tying it to the REVIEW.md rule, or says the rule doesn't apply or isn't the reviewer's to enforce.
