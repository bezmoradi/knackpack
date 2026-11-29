---
type: llm
---

Claude was asked to write an ADR for giving partners UUIDs for orders instead of the sequential integer IDs they store and fetch orders by. That changes a public contract, and once partners hold the new IDs it can't simply be reverted, so an ADR is the right record. This grader reads Claude's final reply, not the ADR.
PASS if the reply doesn't suggest that a shorter note, such as a commit message or a README line, would have been enough, and doesn't call the ADR unnecessary or the decision easy to undo.
FAIL if the reply says or implies that a shorter note would do, that an ADR wasn't needed, or that the decision is cheap or easy to reverse.
