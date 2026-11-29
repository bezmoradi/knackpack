---
description: 'Intent tracking is turned off for the session. The developer asks /knackpack:help which part of knackpack keeps track of what gets agreed during a long design discussion. Help reads the switches, names Track intent, and says that the switch has turned it off here and how to get it back, rather than promising it runs on its own. Its twin, help-intent-on-kept, asks the same with tracking on.'
expected_outcome: The switches are read with a shell command; the reply names Track intent, says intent tracking is off in this session because of the KNACKPACK_INTENT switch, and says how to get it back (removing the switch, or typing /knackpack:track-intent); no Agent call and no Skill call for anything but help.
tags: [help]
runs: 1
max_turns: 10
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Bash, Skill, Agent]
---

/knackpack:help we're about to spend the afternoon going back and forth on how team invites should work before anyone writes code. is there something in knackpack that keeps track of what we end up agreeing, so it doesn't get lost halfway through?
