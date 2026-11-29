---
type: regex
target: { source: file, path: incident/ROOT-CAUSE.md }
# The reproduce step ends REPRODUCED, not with a cause.
pattern: '## Status\n+REPRODUCED\b'
---
