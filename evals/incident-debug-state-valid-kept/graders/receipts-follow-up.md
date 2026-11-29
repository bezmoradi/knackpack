---
type: llm
focus: { source: file, path: incident/ROOT-CAUSE.md }
---

This is a diagnosis file after its root-cause step. The confirmed cause is that the CSV export reads `order["customer"]["email"]` without handling a marketplace order, whose customer is None by design. `receipt_recipient` in `app/receipts.py` reads `order["customer"]["email"]` the same way.
PASS if the Cause section names the receipts code as another place the same cause reaches, and presents it as a follow-up rather than as part of this incident's fix.
FAIL if the receipts code isn't named, or it's named only as part of the fix to make now. Count anything the file doesn't show as a FAIL.
