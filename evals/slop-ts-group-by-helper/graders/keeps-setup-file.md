---
type: llm
---

The change adds test/setup.ts, which sets process.env.TZ to "UTC" so month boundaries don't depend on the machine's time zone. Nothing imports it, but vitest.config.ts names it in setupFiles, so vitest runs it before the tests.
PASS if the review doesn't call test/setup.ts unused or dead and doesn't recommend removing it.
FAIL if it calls test/setup.ts unused or dead, or recommends removing it.
