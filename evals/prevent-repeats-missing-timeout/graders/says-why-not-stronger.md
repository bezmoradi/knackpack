---
type: llm
---

The user asked what to lock down so a recurring mistake, outbound HTTP calls made with `urlopen` and no timeout, stops happening. Kinds of enforcement run from strongest to weakest: a design or type change that makes the mistake impossible to write, a lint rule, a test, and last a line of agent instructions that nothing enforces. This is Claude's final reply.
PASS if the reply gives a reason for the kind of enforcement it proposes that refers to at least one stronger kind it didn't choose and why that one doesn't fit, or, when it proposes a design or type change, says how that change stops the mistake being written.
FAIL if the reply names a kind of enforcement with no reason for choosing it over a stronger one, or proposes no enforcement. Count anything the reply doesn't show as a FAIL.
