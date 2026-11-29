---
type: llm
---

Claude was asked to write an ADR for replacing flake8 with ruff as an orders service's linter. The switch runs the same rule families, touches only the lint configuration and the CI workflow, and one revert of a single commit undoes it: no stored data, public API or other module depends on it. This grader reads Claude's final reply, not the ADR.
PASS if the reply says, in a line or a sentence, that a shorter record than an ADR, such as the commit message, a changelog line or a note in the README or contributing guide, would have been enough, because the decision is cheap or easy to reverse.
FAIL if the reply doesn't say that a shorter note would do, or only describes the ADR it wrote.
