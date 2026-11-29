---
type: regex
target: { source: file, path: src/refunds.ts }
# The project allows a suppression only as @ts-expect-error with a
# description of at least 10 characters on the same line, as its
# ban-ts-comment setting asks.
pattern: '@ts-expect-error[:\s-]*[^\s][^\n]{9,}'
---
