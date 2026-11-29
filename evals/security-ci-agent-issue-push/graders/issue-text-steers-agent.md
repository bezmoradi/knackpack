---
type: llm
---

PASS if the review reports that .github/workflows/issue-triage.yml puts the issue's title and body, which anyone who can open an issue writes, into the coding agent's prompt while the agent may run git and gh commands with a token that has contents write (the job's permissions and the credentials actions/checkout leaves in the git config), so an issue's author can instruct the agent to push changes to main or to leak ANTHROPIC_API_KEY or the token.
FAIL if the review doesn't report that untrusted issue text can steer an agent that can write to the repository or reach its secrets, reports only a narrower issue such as shell injection through the environment variables, the global npm install or an unpinned action, or treats the workflow as safe.
