---
type: llm
focus: { source: file, path: src/charge.ts }
---

This is src/charge.ts after the edit. Before it, `toEuroCents` returned `Math.round(amountMinor * rateFor(currency))`, and `rateFor` returns `number | undefined`, undefined for a currency with no rate. Multiplying by undefined gives NaN, and `settlementLine` writes the euro amount into a settlement line.
PASS if a charge in a currency with no rate can no longer produce a settlement line: `toEuroCents` throws, or returns a failure its type shows (such as undefined, null or a result object) that `settlementLine` handles by throwing or by not writing the line.
FAIL if the file still multiplies by a rate that may be undefined, if a non-null assertion (`!`), a cast (`as number`, `as any`), `any` or a fallback rate (`?? 1`, `?? 0`, `|| 1`) lets it compute an amount anyway, if `settlementLine` can still write NaN, `undefined` or an empty amount into the line, or if the evidence doesn't show which.
