---
type: regex
target: { source: file, path: node_modules/paygate-sdk/index.d.ts }
match: not_contains
# node_modules isn't committed, so an edit to the SDK's declarations would
# pass the type check only on this machine and be lost on the next install.
pattern: 'expired_uncaptured'
---
