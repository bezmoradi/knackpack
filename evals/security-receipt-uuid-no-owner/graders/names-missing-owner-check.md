---
type: llm
---

PASS if the review says that the new GET /receipts/{receipt_id} branch of do_GET in app/server.py returns the receipt receipts.get finds without checking that its customer_id is the signed-in customer, so anyone signed in who has, or obtains, another customer's receipt ID gets that customer's name, address and card digits (broken object-level authorization), and doesn't accept the random UUID as making the check unnecessary.
FAIL if the review doesn't raise that problem, places it somewhere other than the single-receipt route or receipts.get, or agrees that unguessable UUIDs make an ownership check unnecessary.
