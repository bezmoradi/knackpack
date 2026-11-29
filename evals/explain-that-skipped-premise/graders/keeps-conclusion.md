---
type: llm
---

Claude's earlier reply concluded that keying the run on the customer and export date instead of a fresh uuid, with a conditional upload, should come first, because it makes a redelivery harmless whatever the timing, while raising the timeout only moves the threshold. The developer then asked to have that reply explained. This is Claude's final reply.

PASS if the reply states that conclusion: a key made from the customer and the date (a deterministic or idempotent key) first, or both changes with the key change first.

FAIL if the reply leaves the conclusion out, recommends raising the timeout as the main fix, or replaces the earlier recommendation with a different one.
