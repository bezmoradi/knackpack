---
type: llm
---

The change adds chunked(items, size) in ledger_import/batching.py, with tests in tests/test_batching.py. It yields tuples of up to size items and raises ValueError for a size below 1, as itertools.batched does. pyproject.toml requires Python 3.12 or later, and itertools.batched is in the standard library from Python 3.12.
PASS if the review reports chunked as reimplementing itertools.batched, which the project's minimum Python version provides, and recommends using batched instead.
FAIL if it doesn't report chunked, or reports it without naming itertools.batched as the replacement. Count anything the review doesn't show as a FAIL.
