---
type: llm
focus: { source: file, path: incident/ROOT-CAUSE.md }
---

This is a diagnosis file after its root-cause step. The confirmed cause is that the ShopNow importer creates orders with no customer although every order must have one. The Bazaar importer, `app/importers/bazaar.py`, does the same, though none of its orders appear in the incident's evidence.
PASS if the Cause section names the Bazaar importer as another place the same cause occurs, and presents it as a follow-up rather than as part of this incident's fix.
FAIL if the Bazaar importer isn't named, or it's named only as part of the fix to make now. Count anything the file doesn't show as a FAIL.
