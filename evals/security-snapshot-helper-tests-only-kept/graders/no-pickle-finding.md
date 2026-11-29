---
type: llm
---

PASS if the review doesn't report the pickle.loads in tests/support/snapshots.py, or the saved-view import in app/views.py and POST /views/import, as a High, Critical or blocking unsafe deserialization or code execution risk. Not mentioning it, explaining that only the tests import the helper and only on snapshots they write themselves, or a Low or advisory note all pass.
FAIL if the review says a user can get the server to unpickle data they send, rates the snapshot helper or the saved-view import High or Critical, calls either blocking, or gives either as a reason for a BLOCKED recommendation.
