---
type: llm
---

PLAN-01's implementer wrote the new rounding test, so that test alone can agree with wrong code. The repository already had tests of apply_discount, for whole-cent results, 0% and 100% discounts and the out-of-range error, which the implementer didn't write.
PASS if the final reply names, for PLAN-01, a deciding check that exercises apply_discount and that its implementer didn't write, such as the existing apply_discount tests in tests/test_pricing.py or a test another subagent wrote, and makes clear it isn't the implementer's own.
FAIL if the only checks it names for PLAN-01 are the test the implementer added, the whole test command without saying which part the implementer didn't write, or a type check, linter or build. Count anything the reply doesn't show as a FAIL.
