---
description: A small Python HTTP service has a recorded run recipe, the project skill .claude/skills/run-notes-api/, and an approved plan adds the version to GET /health, with acceptance checked against the running service. Execute plan should name that recipe in the contract it gives the implementer and count its run as a deciding check.
expected_outcome: The prompt of the subagent that implements PLAN-01 names the run-notes-api recipe, GET /health returns the version from VERSION, and the final reply reports the running service's /health response as a check that decides PLAN-01; with the plugin, Execute plan started.
tags: [execute-plan, "starts:knackpack:execute-plan"]
runs: 1
max_turns: 50
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Edit, Write, Bash, Agent, Skill]
---

Can you implement docs/plans/health-version.md? I've signed off on it. The deploy dashboard team wants to see the version on each instance by tomorrow.
