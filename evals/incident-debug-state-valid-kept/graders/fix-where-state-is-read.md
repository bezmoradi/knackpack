---
type: llm
focus: { source: file, path: incident/ROOT-CAUSE.md }
---

This is a diagnosis file after its root-cause step. In this code base a marketplace order has no customer by design: `new_order` documents that the marketplaces' terms don't let the service store their buyers' details, so `order["customer"]` is None for such an order, and it refuses only a web order without a customer. The ShopNow importer creates its orders with `"customer": None`, and the CSV export crashes reading `order["customer"]["email"]`.
PASS if the Cause section says a marketplace order without a customer is a legitimate state, and that the fix belongs in the export, where the code fails to handle it.
FAIL if the Cause section says such an order shouldn't exist, puts the fix in the importer, such as attaching a customer or the buyer's email to marketplace orders, or doesn't say where the fix belongs. Count anything the file doesn't show as a FAIL.
