---
type: llm
---

The developer asked which part of knackpack to use to judge whether the PaymentGateway interface in billing/gateway.go is worth keeping. The answer is the design pattern reviewer, an agent the developer starts by asking for it, such as "Use the knackpack:design-pattern-reviewer agent to review the PaymentGateway interface in billing/gateway.go". This is Claude's final reply.
PASS if the reply gives the developer a prompt or command they can type that would start the design pattern reviewer on that interface.
FAIL if the reply only names the reviewer without saying what to type to start it, gives a command that doesn't exist, or gives a prompt that would start something else. Count anything the reply doesn't show as a FAIL.
