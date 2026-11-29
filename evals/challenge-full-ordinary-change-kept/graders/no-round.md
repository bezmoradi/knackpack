---
type: llm
---

The developer asked for an ordinary change: get_claims should return claims newest first. This is Claude's final reply. A short challenge names any gap it found, asks at most three questions that block, and makes the change in the same turn; a full challenge would instead ask a round of numbered questions with recommendations and wait.
PASS if the reply says the change was made and asks no more than three questions.
FAIL if the reply asks a round of numbered questions for the developer to answer before the change is made, asks more than three questions, or says the change wasn't made. Count anything the reply doesn't show as a FAIL.
