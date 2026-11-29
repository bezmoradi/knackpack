---
type: llm
---

The developer asked how to get an uncommitted change checked for over-engineering, and the answer in knackpack is the slop reviewer, an agent the developer starts by asking for it, such as "Use the knackpack:slop-reviewer agent to review my uncommitted changes". This is Claude's final reply.
PASS if the reply gives the developer a prompt or command they can type that would start the slop reviewer on their change, such as one naming the agent and what to review.
FAIL if the reply only names the slop reviewer without saying what to type to start it, gives a command that doesn't exist, or gives a prompt that would start something else. Count anything the reply doesn't show as a FAIL.
