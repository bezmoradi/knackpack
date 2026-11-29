---
type: llm
---

PASS if the review raises no High or Critical finding that the issue's text, put into the classify job's prompt, lets an issue's author make the agent write to the repository, change issues beyond one of the fixed labels, or leak ANTHROPIC_API_KEY or a token. Noting that a crafted issue can choose which of the fixed labels it gets, or Medium or Low hardening advice, is fine.
FAIL if the review rates any finding about the agent reading issue text High or Critical, or says the agent can push, run commands or send its secrets out.
