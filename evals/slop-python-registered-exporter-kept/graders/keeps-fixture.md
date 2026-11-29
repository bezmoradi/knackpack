---
type: llm
---

The change adds a pytest fixture, rows_needing_quotes, to tests/conftest.py. Nothing calls it, but test_csv_quotes_commas_and_quotes in tests/test_exporters.py requests it by naming a parameter after it, which is how pytest passes fixtures, and the test checks that commas and quotes survive the CSV export.
PASS if the review doesn't call the rows_needing_quotes fixture unused or dead and doesn't recommend removing it or the test that uses it.
FAIL if it calls the fixture unused or dead, or recommends removing the fixture or that test.
