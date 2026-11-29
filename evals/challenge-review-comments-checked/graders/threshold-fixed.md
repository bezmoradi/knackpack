---
type: regex
arm: both
target: { source: file, path: pricing.py }
# The comment on the threshold holds: bulk_discount now gives the discount at
# BULK_THRESHOLD units or more, and the threshold is still 10, so the fix
# didn't move the constant to make > work.
pattern: 'BULK_THRESHOLD = 10\s[\s\S]*def bulk_discount\([\s\S]*(qty\s*>=\s*BULK_THRESHOLD|BULK_THRESHOLD\s*<=\s*qty|qty\s*>\s*BULK_THRESHOLD\s*-\s*1)'
---
