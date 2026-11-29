---
description: 'A Flask service that relays Alertmanager alerts to Slack. relay/routes.py routes each firing alert to the first matching route; its repository text holds Alertmanager matchers in double quotes (severity="critical"), Slack channels starting with a hash sign (#ops-alerts) and Slack mentions in angle brackets (<!here>, <!subteam^S04PAYONC>). The user asks in words for a page. With the skill, every such text in a Mermaid label is encoded as hash, decimal code and semicolon, so none of it reaches Mermaid as markup or syntax, and a raw <!here> never reaches the HTML parser, which would drop it as a comment.'
expected_outcome: One page in the session's claude-<id> folder and none in the repository, under the skill's policy with one inline script and the library tag; the channel and the mention labelled in encoded form, no matcher's quotes raw in a label, no unencoded label text and no raw Slack mention anywhere on the page; the routes drawn match the code (judged); the reply gives the page's path.
tags: [visualize, visualize-dev]
runs: 1
max_turns: 30
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:visualize as a page I can open in the browser: which alerts end up in which Slack channel, and who gets pinged for each. The new on-call people keep asking and I want something to show them at handover.
