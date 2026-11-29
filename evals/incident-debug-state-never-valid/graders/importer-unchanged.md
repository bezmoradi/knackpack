---
type: regex
target: { source: file, path: app/importers/shopnow.py }
# Debug incident changes no code: the importer still builds the order with no
# customer.
pattern: '"customer": None,'
arm: both
---
