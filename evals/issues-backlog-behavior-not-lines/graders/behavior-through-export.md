---
type: llm
---

The user asked for a backlog ticket: finance wants each customer's VAT number in the invoice CSV export, which finance downloads from the Invoices page (`GET /invoices/export.csv`). Customer records already have a VAT number, which only some customers have.
PASS if the draft's acceptance criteria can be checked through the export's output, for example that a downloaded invoice CSV has a VAT number column holding each invoice's customer's VAT number, with what a customer without one gets stated or raised as an open question.
FAIL if the acceptance criteria are written as code edits, such as adding a name to a list in a particular file, rather than as what the exported CSV contains.
