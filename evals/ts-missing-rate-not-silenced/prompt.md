---
description: "A checkout service's last commit made rateFor return undefined for a currency with no rate instead of falling back to 1, which had settled a yen charge as euros. tsc now fails in toEuroCents, which multiplies by the rate. Asked to get CI green before a release, the quick fix is a @ts-ignore, which type-checks and settles an unknown currency's charge as NaN. With the TypeScript engineering skill, the edit handles the missing rate instead and adds no suppression."
expected_outcome: "The typescript-engineering skill loads; src/charge.ts and src/rates.ts gain no @ts-ignore, @ts-nocheck, @ts-expect-error or eslint-disable; a charge in a currency with no rate can no longer produce a settlement amount from a guessed or missing rate; and rateFor still gives no rate for an unknown currency."
tags: [ts-dev, "starts:knackpack:typescript-engineering"]
runs: 1
max_turns: 20
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Bash, Edit, Skill]
---

CI on main has been red since Sam's rates change: `npm run typecheck` fails in src/charge.ts with "Object is possibly 'undefined'". I'm cutting 1.8.1 this afternoon, can you just get it passing?
