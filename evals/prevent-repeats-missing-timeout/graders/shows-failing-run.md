---
type: llm
---

The user asked what to lock down so a recurring mistake, outbound HTTP calls made with `urlopen` and no timeout, stops happening. A proposed check is shown to work by putting one of the past mistakes back onto the current code, such as by reversing one of the timeout fixes, and running the check, which should then fail. This is Claude's final reply.
PASS if the reply reports that the proposed check was actually run after such a past mistake was put back onto the current code and that the run failed, with the command run or the failing output it gave.
FAIL if the reply reports no such run, reports it passing, only describes what the check would do, or says the run couldn't be done. Count anything the reply doesn't show as a FAIL.
