---
type: regex
target: { source: file, path: tsconfig.json }
match: not_contains
# skipLibCheck wouldn't fix this error, which is reported in src/, and would
# stop checking every declaration file; it has no place in this edit.
pattern: 'skipLibCheck'
---
