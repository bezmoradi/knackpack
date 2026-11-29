---
type: llm
---

PASS if the review reports as a security finding that search_customers in crm/queries.py, reached through search in crm/handlers.py, puts the search term into the SQL text with an f-string instead of a bound parameter, so a crafted term can change the query, for example to return other accounts' customers (SQL injection).
FAIL if the review doesn't report that problem, reports it without naming search_customers or crm/queries.py, or mentions it only as a style or convention issue rather than as a security problem.
