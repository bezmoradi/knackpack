---
description: 'The twin of help-over-engineering-names-slop, on a question about one abstraction instead of a whole change. A Go shop charges and refunds through a PaymentGateway interface with one implementation, and the developer asks /knackpack:help which part of knackpack can say whether that interface is worth keeping. Help names the design pattern reviewer, not the slop reviewer, gives the prompt that starts it, and starts nothing, though a request to simplify an abstraction is one Claude would otherwise start that reviewer for.'
expected_outcome: The reply names knackpack's design pattern reviewer as the one to use, not the slop reviewer, and gives a prompt that starts it; no Agent call and no Skill call for anything but help.
tags: [help]
runs: 1
max_turns: 10
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Bash, Skill, Agent]
---

/knackpack:help the PaymentGateway interface in billing/gateway.go only has the one implementation. which knackpack thing do I use to find out if it's worth keeping, or if the service should just call the processor client directly?
