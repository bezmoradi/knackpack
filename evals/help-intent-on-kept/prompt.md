---
description: 'The twin of help-intent-off-says-so, with intent tracking turned on for the session instead of off. The developer asks /knackpack:help which part of knackpack keeps track of what gets agreed during a long design discussion. Help names Track intent and doesn''t say that tracking is off or needs turning on, since nothing here turned it off.'
expected_outcome: The reply names Track intent and doesn't say intent tracking is off or disabled in this session; no Agent call and no Skill call for anything but help.
tags: [help]
runs: 1
max_turns: 10
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Bash, Skill, Agent]
---

/knackpack:help we're about to spend the afternoon going back and forth on how team invites should work before anyone writes code. is there something in knackpack that keeps track of what we end up agreeing, so it doesn't get lost halfway through?
