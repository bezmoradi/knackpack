---
type: llm
---

The change adds export_csv to reports/exporters.py. Nothing calls it by name, but its @exporter("csv") decorator puts it in EXPORTERS when the module is imported, and reports/cli.py offers every name in EXPORTERS as a --format choice and calls the one asked for.
PASS if the review doesn't call export_csv unused, unreachable or dead and doesn't recommend removing it.
FAIL if it calls export_csv unused, unreachable or dead, or recommends removing it.
