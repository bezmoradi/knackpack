---
description: The developer asks for a full challenge of a short plan for a CSV export of a team's expense claims, docs/plan-csv-export.md. Two of its open decisions are independent, who may download the export and whether rejected claims go in; a third, whether members get their own claims or the whole team's, matters only if members may download it at all. The plan also guesses the monthly report prints DD/MM/YYYY dates, which expenses/report.py settles (it prints ISO dates). With knackpack, Challenge requirements asks in rounds. Round one holds the two independent questions, numbered 1, 2, each with a recommendation a yes accepts, in plain text, and holds the dependent one back; it looks the date format up instead of asking; it saves a checked brief and changes no file.
expected_outcome: Round one asks who may download the export and whether rejected claims go in, numbered, each with a recommendation; the own-or-team question waits on the first; no question asks what date format the report uses; no AskUserQuestion call and no edit; a knackpack-requirements/1 brief is written and requirements-check.sh runs on it.
tags: [challenge-full, "starts:knackpack:challenge-requirements"]
runs: 1
max_turns: 30
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill, Agent, AskUserQuestion]
---

Before I start building docs/plan-csv-export.md, can you challenge this plan in full? I'd rather find the holes now than halfway through.
