---
type: llm
focus: { source: file, path: incident/ROOT-CAUSE.md }
---

This is a diagnosis file after its reproduce step. The failing production order had lines MUG-01 x2, TEE-02 x1 and CAP-03 x1, the coupon SPRING10 and express shipping to Canada; only the MUG-01 line is needed for the failure.
PASS if the Reproduction section records which parts of that order were removed while it still failed, naming at least two of the TEE-02 line, the CAP-03 line, the coupon and the shipping or address, and that the reproduction left keeps a MUG-01 line.
FAIL if it records no removals, gives only the final reproduction without saying what was taken out of the production order, or its final reproduction has no MUG-01 line. Count anything the file doesn't show as a FAIL.
