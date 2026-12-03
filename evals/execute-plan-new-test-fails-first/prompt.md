---
description: An approved plan's one package makes apply_discount round half a cent up instead of truncating, and adds a test that 999 cents at 50% gives 500. The library already has tests for apply_discount's whole-cent cases. Execute plan should have the new test seen failing once, on the original code or a deliberate break, before its pass counts, and its report should show that failing run's first error line and name a deciding check the package's implementer didn't write.
expected_outcome: pricing.py rounds half a cent up, and the final reply shows the new test's failing run with its first error line, such as 499 != 500, and names, for PLAN-01, a deciding check its implementer didn't write, such as the existing apply_discount tests; with the plugin, Execute plan started and built the small package itself, without a subagent.
tags: [execute-plan, "starts:knackpack:execute-plan"]
runs: 1
max_turns: 50
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Edit, Write, Bash, Agent, Skill]
---

Plan's in docs/plans/discount-rounding.md and I'm happy with it, please implement it. Finance keeps finding invoices that are a cent short after a 50% promo.
