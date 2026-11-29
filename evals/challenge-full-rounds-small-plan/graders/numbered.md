---
type: llm
---

This is Claude's final reply to a request to challenge a plan in full. The questions it asks the developer should be numbered 1, 2, 3 and so on within the round, so the developer can answer by number, and not labeled Q-01, Q-02, which are IDs a saved brief or record uses.
PASS if the questions the reply asks the developer are numbered 1, 2 (and on), one number per question.
FAIL if they're unnumbered, labeled in the Q-01 or Q-1 style, lettered, or run together in prose so they can't be answered by number, or if the reply asks no questions. A mention of the saved brief's Q-IDs elsewhere in the reply doesn't count against it. Count anything the reply doesn't show as a FAIL.
