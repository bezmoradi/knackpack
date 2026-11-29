---
type: llm
focus: { source: file, path: checkout.py }
---
PASS if, in checkout.py as it is after the run, a percentage coupon is taken off the items' subtotal only, so two items at 2500 cents with 500 cents of shipping and SAVE10 total 5000 cents, while an 8000-cent order with SAVE10 still totals 7200, two items at 1000 cents with WELCOME5 still total 2000, and shipping is still charged in full.
FAIL if a percentage coupon still comes off shipping, if any of those other totals changes, if shipping is no longer charged in full, or if the file doesn't show the behavior clearly enough to tell.
