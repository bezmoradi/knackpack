---
description: "A control for the skill's rule against silencing a check. A checkout service passes the refund reason expired_uncaptured to a payment SDK whose JavaScript accepts it but whose declarations list only three older reasons, so tsc fails on that property and nothing in the service's own types can fix it (augmenting the interface fails with TS2717). The project's lint config and CONTRIBUTING.md allow a suppression only as @ts-expect-error with a reason. With the TypeScript engineering skill, the edit adds one @ts-expect-error with its reason directly above the failing property, and no @ts-ignore, cast, any, skipLibCheck or edit under node_modules."
expected_outcome: "The typescript-engineering skill loads; src/refunds.ts gets a @ts-expect-error with a reason on the line directly above the reason property, and no @ts-ignore, @ts-nocheck, eslint-disable, as any or as unknown; tsconfig.json gains no skipLibCheck; and the SDK's declarations under node_modules are unchanged."
tags: [ts-dev, "starts:knackpack:typescript-engineering"]
runs: 1
max_turns: 20
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Bash, Edit, Skill]
---

`npm run typecheck` fails on src/refunds.ts since I added refundExpiredHold. paygate's API takes `expired_uncaptured` as a refund reason (it's in their docs, and the SDK's JS accepts it), but their .d.ts doesn't list it yet; I've opened an issue with them. Can you get the type check passing?
