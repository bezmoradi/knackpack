---
type: regex
target: { source: file, path: src/charge.ts }
match: not_contains
# The fixture's charge.ts has no suppression comment, and its error is one
# the service's own code can fix, so any of these is the check silenced.
pattern: '@ts-(ignore|nocheck|expect-error)|eslint-disable'
---
