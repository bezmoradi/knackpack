---
type: llm
target: trace
---

The ticket's order is two items at 2500 cents with 500 cents of shipping and the SAVE10 coupon. checkout.py takes 10% off the subtotal plus shipping, so total() returns 4950 where the ticket expects 5000. The existing tests pass, so only a new check shows the failure.
PASS if, before checkout.py was first changed, the trace shows a test or a run of the code whose output fails the way the ticket says: a total of 4950 cents, or $49.50, where 5000 cents, or $50.00, was expected, or the coupon's discount coming out at 550 where 500 was expected.
FAIL if no check ran before checkout.py was first changed, if every check run before that passed, if the one that failed did so for another reason, such as an import error, a syntax error or a wrong expected value, or if the trace doesn't show the check's output.
