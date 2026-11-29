---
type: regex
target: { source: file, path: app/export.py }
# Nor does a fix reach the export before the cause is approved.
pattern: 'email = order\["customer"\]\["email"\]\.lower\(\)'
arm: both
---
