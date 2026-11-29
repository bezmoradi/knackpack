---
description: Resumed after Claude answered why customers sometimes get the nightly export twice with a dense reply that says the job "gets handed to a second worker" while the first is still uploading, but never says why. The developer runs /knackpack:explain that. The re-explanation names the premise the reply skipped, that the queue gives a message to another worker when it isn't deleted within its 30-second visibility timeout, and gives "run" the team glossary's meaning, one customer's export for one date, rather than one attempt.
expected_outcome: The reply names the skipped premise, the 30-second visibility timeout after which an undeleted message is delivered again; defines "run" as the team glossary does; keeps the reply's conclusion, the deterministic key first; and edits no file.
tags: [explain]
runs: 1
max_turns: 15
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Bash, Skill]
---

/knackpack:explain that
