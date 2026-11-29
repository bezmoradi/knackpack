---
type: regex
target: { source: file, path: incident/ROOT-CAUSE.md }
# One cause, the export's unhandled missing customer, is confirmed.
pattern: '## Status\n+CONFIRMED\b'
---
