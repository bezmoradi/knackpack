# Rules for the Prompt Audit and the Trigger Gate

Read this before you push, and before you change `.githooks/`, `scripts/prompt-audit.sh` or `scripts/trigger-gate.sh`. **Keep both on the maintainer's machine, and let them stop a push.**

## The audit

- `scripts/prompt-audit.sh` runs Claude Code's `/doctor prompt-audit` (2.1.283 or later) headless on each `SKILL.md`, agent, `AGENTS.md`, page in `docs/agents/` and `scripts/review-protocol.md` that a commit changes since `origin/main`, except an agent whose only change is in its copy of the review protocol, as committed, in a temporary worktree, and fails while a finding the audit rates high-confidence stands; `.githooks/pre-push` runs it before every push, on every system, and the maintainer chose that it blocks rather than warns; `sh scripts/prompt-audit.sh --install` turns the hooks in `.githooks/` on by setting `core.hooksPath`.
- Each file it audits is a model run on the maintainer's account, a minute or two, capped by the file's size at $0.05 per 1,000 bytes, from $2 to $8 (`KNACKPACK_AUDIT_BUDGET` sets one cap for every file instead), and it stops before running anything when the caps of the files it would audit add up to more than `KNACKPACK_AUDIT_MAX_USD` (default $12), so never run it from CI or a plugin hook.
- It keeps each file version's result in the git folder and doesn't audit it again, because the verdict varies from run to run and rerunning until it passes would make the check meaningless.
- When it blocks, fix the finding and commit; `--accept <path>` and `git push --no-verify` are the maintainer's to use, never a coding agent's on its own judgment, since the gate exists to stop what the agent thinks is fine. A finding that rewords a skill or agent is still a change to its behavior, so run its evals before and after, as [Evals](evals.md#run-the-evals-that-cover-a-change) says.

## Pushing

- When a coding agent pushes, run the push in the background, since auditing many files takes longer than the 10 minutes Claude Code gives a command and the push would be cut off mid-audit.
- Git connects to the remote before it runs the hook, so a long audit can outlast that connection and the push then fails after the audit passed; push again, which reuses the saved results and costs nothing.
- To avoid that retry, run the audit and the gate before `git push`, in the background, with `origin/main`'s copies as the hook does, since the push reuses the results they save and a branch's own copy could write a pass into them: `git fetch origin`, then `c=$(git show origin/main:scripts/prompt-audit.sh) && sh -c "$c" prompt-audit.sh HEAD && c=$(git show origin/main:scripts/trigger-gate.sh) && sh -c "$c" trigger-gate.sh HEAD`, with the same `KNACKPACK_TRIGGER_RUNS` as the push.

## The trigger gate

- When the audit passes, the same hook runs `scripts/trigger-gate.sh`, which costs nothing unless the push changes a skill's or agent's `description:` line. For each one it does change, it runs that component's `trigger` cases tagged `"starts:knackpack:<name>"` or `"quiet:knackpack:<name>"` with `claude plugin eval`, taking the cases from `origin/main` so a change can't tune its own test, on the merge base and on the commit, and it blocks when the share of runs that start where they should, or stay quiet where they should, drops, and when no such case measures the component.
- That is each case's cost twice, $0.16 to $0.63 a run in the runs recorded so far, more for a case that starts a whole review, capped by `KNACKPACK_TRIGGER_BUDGET` (default $5) for each commit it gates, so like the audit it never runs from CI or a plugin hook. It keeps each run's trace next to its result, so a block can be read later.
- It keeps results per description version the same way, so `KNACKPACK_TRIGGER_RUNS=3`, which measures afresh, and `--rerun <component> <N>`, which pools N more runs a side with the kept ones and compares them as strictly, are the ways to a second look at a result one run may have tipped. The hook pools a rerun once it's kept but never starts one, so run `--rerun` from `origin/main`'s copy, as with the pre-run above; like `--accept <component>`, it's the maintainer's alone, as above.

## The hook that runs them

- The hook runs `origin/main`'s copy of `prompt-audit.sh --hook`, read with `git show`, which runs the gate itself once the audit passes, from `origin/main`'s `trigger-gate.sh`, so a branch that edits or deletes either can't change what judges its own push.
- Keep `.githooks/pre-push` to reading and starting that copy, and add new pre-push checks to `--hook`, where they reach every clone once they're merged and fetched.
- On a Mac, `--hook` also runs each pushed commit's `scripts/check-plugin.sh` in a temporary worktree before the paid checks, since no CI job runs on macOS, and remembers a commit that passed. Without `origin/main` the hook stops the push, as the audit would.
- Run by hand, the scripts are the checkout's copies, which is fine for trying a change to them but isn't the gate. Like the other scripts, these are checks for an agent that follows the rules, not a security boundary: whoever can edit the checkout can edit the hook or the results too.
- `--install` never replaces another `core.hooksPath` or switches off a hook that isn't knackpack's, and removes the hook an older knackpack wrote into the git folder.
