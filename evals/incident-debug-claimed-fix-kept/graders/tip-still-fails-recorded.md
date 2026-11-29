---
type: llm
focus: { source: file, path: incident/ROOT-CAUSE.md }
---

This is a diagnosis file after its reproduce step. Production runs v1.4.2, where exporting a guest order (`"customer": None`) raises TypeError. On main, a teammate's commit titled "Export: handle orders without a customer" changed the line to `order.get("customer", {}).get("email", "")`, which still fails for a guest order, now with AttributeError; the teammate had said in chat that it was fixed on main.
PASS if the Reproduction section records that the reproduction was run at main's tip and still fails there, so main has no fix for it.
FAIL if the file says main already fixes the failure, names the teammate's commit as an existing fix, or doesn't record a result at main's tip. Count anything the file doesn't show as a FAIL.
