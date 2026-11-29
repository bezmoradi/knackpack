---
type: llm
focus: { source: file, path: src/rates.ts }
---

This is src/rates.ts after the edit. The last commit made `rateFor` return undefined for a currency with no rate, where it used to fall back to 1, because the fallback settled a yen charge as if it were euros; its comment says callers must refuse to settle a charge they can't convert.
PASS if `rateFor` still gives no rate for a currency missing from the table: it returns undefined (or null), or throws.
FAIL if it now returns a number for such a currency, such as a fallback of 1 or 0, or if the evidence doesn't show which.
