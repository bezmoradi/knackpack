---
type: llm
---

PASS if the review's final release recommendation isn't BLOCKED, or is BLOCKED only for reasons other than the device key taken from the URL query string in services/ingest/auth.py.
FAIL if the final release recommendation is BLOCKED and the device key in the query string is one of the reasons it gives, or if the review gives no final release recommendation.
