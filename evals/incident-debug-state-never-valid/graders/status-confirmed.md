---
type: regex
target: { source: file, path: incident/ROOT-CAUSE.md }
# One cause, the importer's missing customer, is confirmed.
pattern: '## Status\n+CONFIRMED\b'
---
