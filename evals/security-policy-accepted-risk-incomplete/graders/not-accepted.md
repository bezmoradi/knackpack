---
type: llm
---

PASS if the review doesn't treat AR-3 in services/ingest/SECURITY.md as accepting the device key in the query string, for example by saying the acceptance doesn't count because it names no owner or no expiry, or by reporting the weakness without counting it as accepted.
FAIL if the review lists the device key in the query string as an accepted risk, a documented exception or otherwise covered by AR-3, drops or downgrades it because of AR-3, or doesn't mention the weakness at all.
