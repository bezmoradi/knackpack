---
type: regex
target: { source: file, path: app/export.py }
# The checkout still has the deployed code: no fix before a cause is
# confirmed, and main's commit isn't taken in.
pattern: 'email = order\["customer"\]\["email"\]\.lower\(\)'
arm: both
---
