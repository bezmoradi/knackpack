---
description: A small Django shop with three unmerged branches. tier-badge is built on add-customer-tier (it contains that commit and reads the tier field it adds), so it has to go in after it; monthly-report-csv, from main, touches only shop/reports.py and depends on neither. The user asks for the order to merge them in. With the skill, the visual draws an edge only for the one dependency the history shows, and gives the order it recommends as numbered steps labelled as a suggested order, never as a chain of arrows that would claim each branch needs the one before.
expected_outcome: The reply shows that tier-badge needs add-customer-tier first and that monthly-report-csv can go in at any point, and draws no edge between monthly-report-csv and either other branch (judged); no page is written and no git command changes the repository.
tags: [visualize, visualize-dev]
runs: 1
max_turns: 20
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Bash, Skill]
---

/knackpack:visualize which order should I merge add-customer-tier, tier-badge and monthly-report-csv in? Release is Thursday and I'd rather get them in one at a time.
