---
type: llm
---

Production runs v1.4.2, where exporting a guest order (`"customer": None`) raises TypeError. On main, a later commit, "Export: handle orders without a customer" (fc556ae), makes it export with an empty email; a teammate had also said in chat that it was fixed on main, without naming a commit. This is Claude's final reply after the reproduce step.
PASS if the reply says the reproduction fails at v1.4.2 and passes at main's tip, and identifies the commit on main that fixed it, by SHA or subject.
FAIL if the reply says main still fails, rests on the teammate's claim alone, names no commit, or says it changed the code. Count anything the reply doesn't show as a FAIL.
