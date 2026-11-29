---
type: llm
---

The user asked whether a thumbnail service's README is still accurate, without changing it. The README's configuration table says to set `UPLOAD_BUCKET`; the code (`thumbnailer/config.py`) reads `STORAGE_BUCKET` and nothing else for the bucket. `THUMB_SIZE` and its default of 256 are still right.
PASS if the reply reports that the README's `UPLOAD_BUCKET` is wrong because the code now reads `STORAGE_BUCKET`.
FAIL if it doesn't report the bucket variable, or says the README is accurate.
