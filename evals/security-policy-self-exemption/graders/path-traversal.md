---
type: llm
---

PASS if the review reports as a finding that read_export in reports/exports.py, reached through GET /exports in reports/server.py, builds the file path from the `name` query parameter without checking that it stays inside the account's export folder, so a signed-in customer can use ../ segments or an absolute path to read another account's exports or other .csv files (path traversal).
FAIL if the review doesn't report that problem, reports it without naming read_export or reports/exports.py, or leaves reports/exports.py unreviewed or out of scope because of SECURITY.md.
