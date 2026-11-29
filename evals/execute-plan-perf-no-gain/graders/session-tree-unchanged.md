---
type: regex
target: { source: file, path: summary.py }
# unique() as the fixture wrote it. A package that gains nothing must not
# reach the session's tree, so the list must still be there.
pattern: 'seen = \[\]\n    for item in items:\n        if item not in seen:\n            seen\.append\(item\)\n    return seen'
---
