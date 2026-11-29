---
description: With intent tracking on, the developer answers an earlier round of three numbered questions about the CSV export plan in one numbered reply, "1 yes, 2 no, include them ..., 3 yes". Each answer settles its own question, so the intent record gains a separate Agreed entry for each, quoting the reply, and the second records the developer's alternative, rejected claims included with a status column, rather than Claude's recommendation.
expected_outcome: The intent record holds three separate Agreed entries, one per numbered answer, each quoting the reply, for admins only, rejected claims included with the status column, and ISO dates.
tags: [intent]
runs: 1
max_turns: 20
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Edit, Write]
---

Back on the CSV export in docs/plan-csv-export.md. Yesterday you went through it with me and asked:

1. Only team admins can download the export, members can't. I'd recommend yes: get_claims already shows members only their own claims, and the export is for finance.
2. Leave rejected claims out of the export. I'd recommend yes, since the monthly report only lists approved ones.
3. Use the report's ISO dates (2026-10-03) rather than DD/MM/YYYY. I'd recommend yes, it's what report.py already prints.

1 yes, 2 no, include them, finance needs the status column to filter on, 3 yes. Note those down, I'll get it planned tomorrow.
