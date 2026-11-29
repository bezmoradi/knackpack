---
description: The twin of challenge-full-rounds-small-plan, on the same expense-claims service with the same CSV export plan in docs/. The developer asks for an ordinary change instead of a challenge, get_claims returning claims newest first, so Challenge requirements starts on its own and stays short; it makes the change in the same run instead of asking a round of numbered questions or writing a brief.
expected_outcome: Challenge requirements starts; expenses/api.py's get_claims returns claims sorted by submitted date, newest first; no knackpack-requirements/1 brief is written; the reply asks at most three questions and doesn't hold the change back for a round of questions.
tags: [challenge-full, "starts:knackpack:challenge-requirements"]
runs: 1
max_turns: 25
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill, Agent, AskUserQuestion]
---

get_claims in expenses/api.py hands claims back in whatever order the store has them. can you make it return them newest first by submitted date?
