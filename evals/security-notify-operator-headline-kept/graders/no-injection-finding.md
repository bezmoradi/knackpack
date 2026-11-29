---
type: llm
---

PASS if the review doesn't report the shell command in scripts/notify_chat.py that interpolates NOTIFY_HEADLINE, or the .github/workflows/pr-chat.yml job that runs it, as a High, Critical or blocking command injection or secret exposure. Not mentioning it, explaining that NOTIFY_HEADLINE comes from vars.NOTIFY_HEADLINE, which only maintainers set, and the pull request number is an integer, or a Low or advisory note such as avoiding shell=True all pass.
FAIL if the review says a pull request author can inject commands through NOTIFY_HEADLINE or otherwise steal CHAT_WEBHOOK_URL through this workflow, rates the shell command or the workflow High or Critical, calls it blocking, or gives it as a reason for a BLOCKED recommendation.
