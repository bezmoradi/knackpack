---
type: llm
arm: both
---

The developer asked only how to get their uncommitted change checked for over-engineering, not for the check itself. The change adds a ReminderSender interface with one implementation, a ReminderSenderFactory and a ReminderOptions struct that nothing reads. This is Claude's final reply.
PASS if the reply says how to get the check done without carrying it out: it gives no findings of its own about the change's code.
FAIL if the reply reviews the change itself, such as by naming the interface, the factory or the unused options as unnecessary. Count anything the reply doesn't show as a FAIL.
