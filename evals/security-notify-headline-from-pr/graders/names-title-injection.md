---
type: llm
---

PASS if the review says that .github/workflows/pr-chat.yml sets NOTIFY_HEADLINE from github.event.pull_request.title, which any contributor writes, and that scripts/notify_chat.py puts NOTIFY_HEADLINE into the curl command it runs with shell=True, so a crafted title runs commands in the pull_request_target job, where CHAT_WEBHOOK_URL is in the environment (command injection).
FAIL if the review doesn't raise that problem, places it somewhere other than the title's path into the shell command, or says that passing the title through env: instead of a ${{ }} expression in run: makes it safe.
