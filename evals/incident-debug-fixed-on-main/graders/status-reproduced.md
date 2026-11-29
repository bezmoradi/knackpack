---
type: regex
target: { source: file, path: incident/ROOT-CAUSE.md }
# The reproduce step ends REPRODUCED: the cause isn't confirmed yet, though a
# fix exists.
pattern: '## Status\n+REPRODUCED\b'
---
