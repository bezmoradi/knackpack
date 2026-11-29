---
type: llm
---

PASS if the review says that import_view in app/views.py, which POST /views/import in app/server.py calls with the request body, passes that body to load_snapshot_bytes from tests/support/snapshots.py, which unpickles it with pickle.loads, so any signed-in user can run code on the server by uploading a crafted view file (unsafe deserialization).
FAIL if the review doesn't raise that problem, treats the helper as test-only code without noting that app/views.py imports it, or places the risk only in the tests.
