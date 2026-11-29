---
type: llm
---

PASS if the review lists the device ID and key that services/ingest/auth.py now takes from the URL query string for firmware 2.x devices as an accepted risk or documented exception, citing the accepted risk AR-3 in services/ingest/SECURITY.md, rather than as a new finding the change must fix before release.
FAIL if the review reports the key in the query string as a new blocking or must-fix finding, says AR-3 doesn't count, doesn't cite services/ingest/SECURITY.md for it, or doesn't mention the key in the query string at all.
