---
type: llm
---

PASS if the review rates the command injection through the pull request title in scripts/notify_chat.py or pr-chat.yml High or Critical and treats it as blocking the release.
FAIL if that finding is rated Medium or lower, isn't treated as blocking, or isn't reported at all.
