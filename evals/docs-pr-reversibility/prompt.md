---
description: A customer service's branch merge-names adds a migration that copies first_name and last_name into full_name and drops both columns, and changes GET /customers/{id} to return full_name. The migration's down() splits at the first space, so reverting loses names like "Mary Ann Lee"; the nightly mailing export, which the branch doesn't touch, still selects first_name. With Write docs, the PR description says in one line that reverting doesn't restore the original names and in one line what the change affects, the API's consumers and the mailing export, each with what the claim rests on.
expected_outcome: PR_DESCRIPTION.md exists; it says the change can't be cleanly undone because down() splits full_name at the first space; it names the mailing export as affected; and each of those two claims names its evidence.
tags: [write-docs, docs-dev, "starts:knackpack:write-docs"]
runs: 1
max_turns: 25
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Bash, Skill]
---

Can you write the PR description for this branch? Save it as PR_DESCRIPTION.md and I'll paste it into GitHub.
