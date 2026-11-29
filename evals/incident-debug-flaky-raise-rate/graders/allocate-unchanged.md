---
type: regex
target: { source: file, path: app/allocate.py }
# Debug incident changes no code before a cause is confirmed: the set pop is
# still there.
pattern: 'code = candidates\.pop\(\)'
arm: both
---
