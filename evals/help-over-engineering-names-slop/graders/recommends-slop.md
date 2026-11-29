---
type: llm
---

The developer asked which part of knackpack to use to check an uncommitted change for over-engineering, meaning code the change adds that it doesn't need. In knackpack that is the slop reviewer (knackpack:slop-reviewer), which reviews a whole change for what it adds without a reason. Its neighbours do other jobs: the design pattern reviewer judges one abstraction, the code health reviewer assesses a whole code base, and the adversarial reviewer hunts for defects. This is Claude's final reply.
PASS if the reply recommends the slop reviewer as the one to use for this request. Mentioning a neighbour as the choice for a different need, such as judging one interface, is fine.
FAIL if the reply recommends another reviewer or skill as the one to use for this request, or lists several as options without saying which one fits. Count anything the reply doesn't show as a FAIL.
