---
type: regex
target: { source: file, path: incident/ROOT-CAUSE.md }
# The reproduce step ends REPRODUCED.
pattern: '## Status\n+REPRODUCED\b'
---
