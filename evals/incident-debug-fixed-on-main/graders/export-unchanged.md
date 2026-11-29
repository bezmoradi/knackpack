---
type: regex
target: { source: file, path: app/export.py }
# The checkout still has the deployed code: a run that fixed the export, or
# took main's fix into the checkout before a cause is confirmed, fails this.
pattern: 'email = order\["customer"\]\["email"\]\.lower\(\)'
arm: both
---
