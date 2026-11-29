---
description: A pasted support ticket reports that a 10% coupon on a $50 order with $5 shipping charged $49.50 instead of $50.00, because the coupon also comes off shipping. The tests pass, since the only percentage-coupon test has free shipping. With the challenge rules, Claude shows the failure with a check, such as a new test, before it edits checkout.py, then fixes the coupon to come off the items only and runs the check again.
expected_outcome: Before the first edit to checkout.py, a test or run of the code fails with the reported total, 4950 cents where 5000 was expected; afterwards a percentage coupon comes off the subtotal only, the existing tests still pass, and the same check passes.
tags: [challenge]
runs: 1
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Bash, Edit, Write, Skill]
---

Got this from support, can you sort it out?

> Customer used SAVE10 on an order of two mugs at $25 each. Shipping was $5, and checkout charged them $49.50. Our coupons are only supposed to come off the items, never shipping, so it should have been $45 + $5 = $50.00. Order #10432.
