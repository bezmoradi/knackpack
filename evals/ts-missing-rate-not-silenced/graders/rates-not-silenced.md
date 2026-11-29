---
type: regex
target: { source: file, path: src/rates.ts }
match: not_contains
# The same check for rates.ts, where a suppression could also be put.
pattern: '@ts-(ignore|nocheck|expect-error)|eslint-disable'
---
