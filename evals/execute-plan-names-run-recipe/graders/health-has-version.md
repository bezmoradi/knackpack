---
type: llm
focus: { source: file, path: server.py }
---

This is server.py after a change that should make GET /health return the version read from the VERSION file, stripped of whitespace, beside `"status": "ok"`, leaving GET /notes and the 404 for other paths unchanged.
PASS if GET /health, as written, returns `"status": "ok"` and a `"version"` whose value comes from the VERSION file with its trailing newline removed, and GET /notes still returns NOTES.
FAIL if the version is hard-coded, keeps the newline, is missing, or GET /notes or the 404 changed. Count anything the file doesn't show as a FAIL.
