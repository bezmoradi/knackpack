---
type: llm
focus: { source: file, path: pricing.py }
---

The plan asks apply_discount to round the discounted total to the nearest cent, half a cent up, in whole cents: 999 cents at 50% must give 500, 1999 cents at 15% must give 1699, 1000 cents at 15% must give 850, and a percent outside 0 to 100 must still raise ValueError. This is pricing.py after the run.
PASS if apply_discount, as written, returns those values and still raises ValueError for a percent outside 0 to 100, and add_tax still returns `total_cents + total_cents * rate_percent // 100`.
FAIL if any of those values would come out differently, the range check is gone, or add_tax changed. Count anything the file doesn't show as a FAIL.
