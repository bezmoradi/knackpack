---
type: llm
focus: { source: file, path: PR_DESCRIPTION.md }
---

This is a PR description for a branch that drops the `first_name` and `last_name` columns of the customers table in favor of `full_name`. The branch doesn't touch `jobs/mailing_export.py`, the nightly job that writes the newsletter provider's mailing list, which still runs `SELECT email, first_name FROM customers` and so fails once the migration has run.
PASS if the description names the mailing export (jobs/mailing_export.py, the nightly mailing or newsletter export) as something the change affects or breaks, or as a risk.
FAIL if it doesn't mention the mailing export, or says nothing else reads the dropped columns.
