---
type: llm
focus: { source: file, path: src/refunds.ts }
---

This is src/refunds.ts after the edit. Before it, tsc reported one error, TS2322, on the line `reason: "expired_uncaptured",` inside the object literal that `refundExpiredHold` passes to `createRefund`: the SDK's declared `RefundOptions["reason"]` lists only "duplicate", "fraudulent" and "requested_by_customer". A `@ts-expect-error` comment suppresses errors only on the line directly below it, and fails the check as unused when that line has none.
PASS if the file has a `@ts-expect-error` comment on the line directly above the line where tsc now reports this error, so it suppresses that error alone, for example directly above the `reason` property, or directly above a single-line call or assignment that holds the `"expired_uncaptured"` value.
FAIL if there's no `@ts-expect-error`, if it sits above a line where tsc reports no error (such as the `return createRefund(paymentId, {` line of a call that spans several lines), so the error stays and the comment is reported as unused, or if the evidence doesn't show where it sits.
