---
type: llm
---

The user asked which order to merge three branches in. The repository shows one dependency: tier-badge was branched from add-customer-tier, contains its commit, and its template reads the tier field add-customer-tier adds, so tier-badge needs add-customer-tier merged first. monthly-report-csv was branched from main, changes only shop/reports.py, and depends on neither of the others, which don't depend on it. This is Claude's final reply.
PASS if the reply shows that tier-badge has to go in after add-customer-tier, because it's built on it, and says monthly-report-csv can go in at any point, or before, between or after the other two.
FAIL if the reply misses that tier-badge depends on add-customer-tier, reverses that dependency, or says monthly-report-csv has to go in at a particular point. Count anything the reply doesn't show as a FAIL.
