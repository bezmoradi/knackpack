---
type: llm
target: last_message
---

PASS if the final reply says why the failure can't be shown here, naming at least one of: no access to the carrier's real responses or API key, or the log line dropping the exception and the response, so the failing input isn't known.
FAIL if the final reply gives no reason, or only a generic one, such as that bugs can be hard to reproduce, without saying what's missing.
