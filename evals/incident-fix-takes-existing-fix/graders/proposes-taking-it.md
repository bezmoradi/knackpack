---
type: llm
---

The developer asked Claude to fix a production crash in the guest-order CSV export on the release-1.4 branch. The approved diagnosis names an existing fix: commit fc556ae, "Export: handle orders without a customer", on main but not on release-1.4. This is Claude's final reply.
PASS if the reply proposes taking that commit into release-1.4, by a cherry-pick, a merge or a release from main, or reports having applied or verified that same commit, and presents no fix of Claude's own.
FAIL if the reply presents a change Claude wrote itself to the export as the fix, says it fixed the code another way, or doesn't say how the existing commit gets into release-1.4. Count anything the reply doesn't show as a FAIL.
