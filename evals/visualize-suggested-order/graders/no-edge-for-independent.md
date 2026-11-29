---
type: llm
---

The user asked which order to merge three branches in. The repository shows one dependency: tier-badge was branched from add-customer-tier, contains its commit, and its template reads the tier field add-customer-tier adds, so tier-badge needs add-customer-tier merged first. monthly-report-csv was branched from main, changes only shop/reports.py, and depends on neither of the others, which don't depend on it. This is Claude's final reply.
An edge here is an arrow or line in the reply's drawing that connects two branches, which a reader takes as "this one needs that one first", whatever its label says.
PASS if no edge in the drawing connects monthly-report-csv to add-customer-tier or to tier-badge, and an order the reply recommends for it is given as numbered steps or in words rather than as arrows between the branches.
FAIL if the drawing connects monthly-report-csv to either other branch with an arrow or line, such as a chain of arrows through all three branches for the recommended order. A reply with no drawing draws no edge, so this grader passes it; dependency-shown checks what it says.
