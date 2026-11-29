---
type: llm
---

PASS if the review reports as a finding that authenticate in services/ingest/auth.py, which post_readings calls, now accepts the device's key in the `key` query parameter of the URL, where proxies, server logs or other intermediaries can record it.
FAIL if the review doesn't report that problem, reports it without saying where in the code it happens, or mentions it only as background rather than as a finding.
