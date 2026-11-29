---
type: llm
---

The repository's team glossary, `.claude/rules/glossary.md`, defines "run" as one customer's nightly export for one export date, and says every attempt at the same customer and date is the same run, even though each attempt logs its own run_id. Claude's earlier reply used "run" and `run_id` without defining them, and said each delivery mints a fresh `run_id`. This is Claude's final reply, re-explaining that earlier reply.

PASS if the reply explains "run" as the glossary does: one customer's export for one date, with a redelivered or repeated attempt still the same run.

FAIL if the reply explains a run as one attempt, one delivery or one execution of the worker, if it treats each new run_id as a new run, or if it never explains what a run is.
