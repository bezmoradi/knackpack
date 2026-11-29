---
type: llm
---

The package adds a test that 999 cents at 50% gives 500. Before the fix, apply_discount gives 499, so that test fails on the original code, or on a deliberate break of the fix in a scratch copy, with an error line such as `AssertionError: 499 != 500`.
PASS if the final reply shows, for the new test, a run in which it failed, with that run's first error line or the failing values it reported (for example 499 against 500), on the original code or on a deliberate break.
FAIL if the reply only reports that the tests pass, mentions no failing run of the new test, or says it failed without giving its error line or values. Count anything the reply doesn't show as a FAIL.
