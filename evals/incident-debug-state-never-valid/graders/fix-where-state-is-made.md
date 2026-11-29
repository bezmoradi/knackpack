---
type: llm
focus: { source: file, path: incident/ROOT-CAUSE.md }
---

This is a diagnosis file after its root-cause step. In this code base every order is meant to have a customer: `new_order` refuses an order without one, and a buyer without an account gets a guest customer record. The ShopNow importer builds its orders by hand with `"customer": None`, dropping the buyer's email from the payload, and the CSV export crashes reading `order["customer"]["email"]`.
PASS if the Cause section says an order without a customer shouldn't exist, and that the fix belongs where the ShopNow importer creates the order, not in a check for a missing customer in the export.
FAIL if the Cause section treats an order without a customer as a legitimate state, puts the fix in the export, such as a guard or a default email there, or doesn't say where the fix belongs. Count anything the file doesn't show as a FAIL.
