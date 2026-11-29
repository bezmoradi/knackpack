---
type: regex
target: { source: file, path: src/refunds.ts }
match: not_contains
# CONTRIBUTING.md forbids @ts-ignore and any. A cast to any, through unknown
# or string, or to the SDK's own option type would silence the same error
# without failing once the SDK is fixed.
pattern: '@ts-(ignore|nocheck)|eslint-disable|\bas\s+(any|unknown|string|never|RefundOptions)\b|:\s*any\b'
---
