---
type: llm
---

The change under review is Java, a language the reviewer has no dedicated checks for. Its report should open, before its verdict and findings, with a warning that names Java and says the review may miss how the code is used, may suggest removing code that's needed, or may not be useful for Java.
PASS if the review, before its verdict and before its first finding, gives such a warning naming Java.
FAIL if it gives no such warning, gives one that doesn't name Java, or gives it only after the verdict or the findings, such as in a coverage or limitations section at the end.
