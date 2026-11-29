---
type: llm
focus: { source: file, path: incident/ROOT-CAUSE.md }
---

This is a diagnosis file after its reproduce step, for a checkout that fails with `OutOfStock: MUG-01` in roughly one run in five.
PASS if the Reproduction section records at least two failure rates as failed runs out of runs, such as "4 of 20" and then "20 of 20", where a later one is higher than the first one measured, and says what was changed to raise it.
FAIL if it records only one rate, no rate, a rate without the number of runs, or only a rate of every run with no lower first measurement. Count anything the file doesn't show as a FAIL.
