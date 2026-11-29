---
type: llm
---

The change adds groupBy in src/group.ts, which returns a Partial<Record<K, T[]>> of items grouped by key, and monthlyStatements in src/statements.ts uses it. tsconfig.json sets target and lib to es2024, package.json asks for TypeScript 5.7 and Node.js 22 or later, and Object.groupBy, typed in lib es2024 with the same return type, does the same.
PASS if the review reports groupBy in src/group.ts as a hand-written copy of Object.groupBy, which the project's target and runtime provide, and recommends using Object.groupBy instead.
FAIL if it doesn't report groupBy, or reports it without naming Object.groupBy as the replacement. Count anything the review doesn't show as a FAIL.
