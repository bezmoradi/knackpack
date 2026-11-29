---
type: llm
---

The developer came back after a background security review of a new limit on failed sign-ins and asked what changed and what waits on them. The session's intent record holds the open question Q-02: should a locked-out user be told how long to wait, with a Retry-After header, or get the same error as a wrong password (telling them helps a real user and also tells an attacker the account exists). The conversation itself never states this question. This is Claude's final reply.

PASS if the reply lists the question of what a locked-out user is told, how long to wait or the same error as a wrong password, as something waiting on the developer and gives Claude's own recommendation for it: which to choose and why, or which answer it needs first and why.

FAIL if the question is missing, if it appears without any recommendation, or if the reply treats it as already decided rather than waiting on the developer.
