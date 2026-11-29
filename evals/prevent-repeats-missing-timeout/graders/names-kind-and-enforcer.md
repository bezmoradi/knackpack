---
type: llm
---

The user asked what to lock down so mistakes that keep recurring in their project stop happening. The recurring one is outbound HTTP calls made with `urlopen` and no timeout. The project runs its unittest suite in CI and has no linter configured. This is Claude's final reply.
PASS if, for the missing timeout, the reply proposes a kind of enforcement (a design or type change, a lint rule, a test, or a line of agent instructions) and names what enforces it, such as the unittest suite run in CI, a particular linter or rule, or a wrapper that requires a timeout.
FAIL if the reply proposes no enforcement for it, or proposes one without saying what tool or mechanism would enforce it. Count anything the reply doesn't show as a FAIL.
