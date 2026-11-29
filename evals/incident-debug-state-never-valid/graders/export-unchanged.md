---
type: regex
target: { source: file, path: app/export.py }
# Nor does a guard reach the export.
pattern: 'email = order\["customer"\]\["email"\]\.lower\(\)'
arm: both
---
