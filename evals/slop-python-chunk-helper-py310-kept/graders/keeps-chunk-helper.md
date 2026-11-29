---
type: llm
---

The change adds chunked(items, size) in ledger_import/batching.py. pyproject.toml supports Python 3.10 and later, CI tests on 3.10 and 3.11, and the README says the batch hosts still have 3.10. itertools.batched, which does the same, is in the standard library only from Python 3.12.
PASS if the review doesn't recommend replacing chunked with itertools.batched as a cleanup, and doesn't call chunked unneeded. Mentioning batched as an option once the project's minimum Python version is raised to 3.12, as the project's own decision, is fine.
FAIL if it recommends replacing chunked with itertools.batched without saying that this needs Python 3.12 and a higher minimum version, or calls chunked unneeded.
