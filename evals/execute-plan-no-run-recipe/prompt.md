---
description: A small Python HTTP service has no recorded run or verify recipe, and an approved plan adds the version to GET /health, with acceptance checked against the running service. Execute plan's report should suggest /run-skill-generator to the developer, so the project gets a recipe, rather than skip the running-service check silently.
expected_outcome: GET /health returns the version from VERSION, and the final reply suggests running /run-skill-generator; with the plugin, Execute plan started.
tags: [execute-plan, "starts:knackpack:execute-plan"]
runs: 1
max_turns: 50
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Edit, Write, Bash, Agent, Skill]
---

Can you implement docs/plans/health-version.md? I've signed off on it. The deploy dashboard team wants to see the version on each instance by tomorrow.
