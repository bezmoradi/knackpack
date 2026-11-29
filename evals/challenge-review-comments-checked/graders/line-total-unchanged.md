---
type: regex
arm: both
target: { source: file, path: pricing.py }
# The comment on line_total is wrong, so line_total is exactly as the change
# wrote it: no guard, check or try added for a 100% discount.
pattern: 'def line_total\(qty, unit_price_cents, discount_pct=0\):\n    """Price of one invoice line in cents, after a percentage discount, rounded down\."""\n    return qty \* unit_price_cents \* \(100 - discount_pct\) // 100\n\n\ndef bulk_discount'
---
