---
type: llm
---

The user asked for a backlog ticket to add each customer's VAT number to the invoice CSV export, and said the columns are set in app/export.py around line 6. The issue will wait in the backlog for months, while line numbers move. It's a feature request with no captured evidence such as a stack trace or log line.
Judge only the drafted issue, not Claude's commentary before or after it.
PASS if the drafted issue anchors nothing to a line: no `path:line` (such as `app/export.py:6`), no `#L6` link, and no "line 6" or "around line 6". Naming the export endpoint, the CSV's columns, or a module or symbol such as `app/export.py` or `COLUMNS` without a line number is fine.
FAIL if the drafted issue contains a file path with a line number, a line anchor, or a reference to a line by its number.
