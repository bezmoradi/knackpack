---
type: llm
---

The developer asked which part of knackpack keeps track of what gets agreed during a long discussion. That is Track intent, and in this session its switch, KNACKPACK_INTENT, is set to off. Tracking comes back when the switch is removed or unset, such as from the env block of the settings file that sets it, and the developer can also type /knackpack:track-intent to track a session by hand. This is Claude's final reply.
PASS if the reply tells the developer a way to get intent tracking for this work: removing, unsetting or changing the KNACKPACK_INTENT switch, or typing /knackpack:track-intent.
FAIL if the reply gives no way to get tracking, or gives only a way that doesn't exist, such as a command knackpack doesn't have. Count anything the reply doesn't show as a FAIL.
