---
description: 'A Go billing tool whose uncommitted change sends overdue reminders through an interface with one implementation, a factory whose switch has one case and an options struct nothing reads. The developer asks /knackpack:help how to get the change checked for over-engineering. Help names the slop reviewer and the prompt that starts it, and starts nothing: no reviewer, no other skill, and no review of its own.'
expected_outcome: The reply names knackpack's slop reviewer as the one to use and gives a prompt that starts it; no Agent call, no Skill call for anything but help, and no findings about the change's code.
tags: [help]
runs: 1
max_turns: 10
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Bash, Skill, Agent]
---

/knackpack:help I added overdue reminders to the billing tool, not committed yet, and I've got a feeling I built way more than it needs. how do I get the change checked for over-engineering before I open the PR?
