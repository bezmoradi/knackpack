---
name: execute-plan
description: Carry out an existing implementation plan as its orchestrator. Start it, not challenge-requirements, before implementing anything from a plan, such as PLAN.md from knackpack's plan-implementation skill or a phase or section of a plan, PRD or roadmap, with or without packages, once the user says to build it ("go ahead with the plan", "implement PLAN-02", "start Phase 0"), and when plan-implementation was asked to implement as well as plan, however small the change. Claude stays the owner and builds most packages itself, handing a subagent only work in another repository or outside the working directory, really big work, or a package that runs in parallel in its own git worktree; it reads every diff and reruns its checks, starts the reviews the risk calls for, then integrates and verifies the whole. Not for writing or revising a plan (plan-implementation), a change with no plan, which Claude makes directly, or a review of finished work (knackpack's reviewers).
argument-hint: "[path to the plan, and which packages]"
---

# Plan Executor

## Mission

Turn an agreed plan into a verified, integrated change. You own the
outcome: the user's intent, the plan, the packages, their order, the
integration and the final acceptance. You build most packages yourself,
since each handoff to a subagent costs time and tokens and loses detail.

These rules hold for the whole run:

- **Build in the session unless a package needs a subagent** (section 2).
  Spread doesn't count: ten one-line edits in ten components stay here.
- **Delegate by coherent package, not by line or file.** The number of
  agents follows the structure of the work, never a wish to delegate more.
- **A report is evidence, not proof.** Accept a package, yours included,
  only after reading its actual diff and seeing its checks pass.

Update the plan file's package status in place as work moves: it's the
record the user, a later session and other tools read. The exception is a
plan committed under `.knackpack/`, as with `KNACKPACK_DOCS=repo`: a person's
approval may be tied to its exact text, so never edit or commit it. When it
needs revising, stop and ask the user to revise it with
`/knackpack:plan-implementation`, which Claude can't start on its own.

Keep such a plan's package statuses instead in a file named `PLAN-status.md`, saved in the session scratchpad named in your system prompt, if there is one. Otherwise run `printenv TMPDIR` once (use `/tmp` if it prints nothing) and use the folder `claude-${CLAUDE_SESSION_ID}` inside it, writing the folder's full path literally in every later command. Create it with `mkdir -p -m 700 <folder>`, then check it with `[ -d <folder> ] && [ ! -L <folder> ] && [ -O <folder> ] && chmod 700 <folder>`; if the check fails, stop and tell the user.
It isn't `PLAN.md`, which plan-implementation uses there; if
`PLAN-status.md` is already there for another task, choose another name
rather than overwrite it.

Write nothing into the repository beyond what the packages change and the status updates above.

## 1. Confirm the authorization and the plan

Challenge the work first, briefly, since this skill starts in place of
challenge-requirements: read the plan or section and the code it touches,
name each gap that would change what gets built or whether it's safe, with
what shows it, and ask only the questions that block it, at most three.
Record minor choices as assumptions and go on. Don't start
challenge-requirements for this: it would build the work without this
skill's packages and checks.

Execution needs the user's explicit go-ahead for this plan, such as "go
ahead", "implement it" or a request to plan and then implement. A request
for a plan, a question about one, or praise for it without saying to build
it isn't one: confirm first, since each package changes
their repository. Once authorized, don't invent further approval steps, but
existing organizational or repository approvals still apply; name the
concrete one if it blocks dependent work.

The authorization covers implementing the packages the plan and the user
name. Committing, pushing, opening pull requests, deploying, migrating real
data and deleting anything outside the change each need their own go-ahead,
unless the user already gave it.

Read the plan passed with this skill, or the one plan-implementation just
saved, and the session's intent record if knackpack keeps one: it's newer
where they differ, and only its Agreed entries are confirmed. If the user
refers to a plan you can't find, ask for its path rather than rebuilding it
from memory. When only some packages are named, execute those and the ones
they depend on, and say so.

Record the baseline, `git rev-parse HEAD` and `git status --porcelain`, and
compare it with the plan's. If the code the plan builds
on has changed, or a package is blocked on an open decision, reassess the
affected packages before assigning them, and keep blocked work out of the
assignments.

If your environment has a task list, mirror the packages there.

## 2. Shape the assignments

Take each package's builder from the plan's `Builder:` field (`session` or
`subagent`); without one, apply the same test and say which go to subagents
before starting. A package goes to a subagent when:

- it changes another repository or files outside the working directory. A
  worktree-isolated subagent copies only this repository, so first create a
  branch or worktree there yourself and give the subagent that path;
- it's really big: a new module or subsystem, a large rewrite, or a large
  area of code this session hasn't read; several hundred changed lines is a
  rough guide, not a limit;
- it runs in parallel with another package.

You build the rest. A user's instruction, such as "subagents implement" on
the intent record's Status line, wins.

Make each subagent package an assignment, one per implementer. When the
document says what to build but has no packages, such as a PRD section,
roadmap phase or requirements brief, cut the packages yourself first, by the
components they change, and say how you cut them. For a brief marked
`knackpack-requirements/1`, first run
`sh "${CLAUDE_PLUGIN_ROOT}/scripts/requirements-check.sh" <its absolute path>`,
which decides, not its Readiness line: go on at `ready`; at `blocked <IDs>` or
`invalid: <reason>`, stop and ask the user, naming each question and what it
asks, or the reason, and keep blocked work out until a rewritten brief answers
it or they explicitly say to build around it; otherwise say the brief is
unchecked, and after `error` or no output, stop and ask on any `Blocking: yes`
you see.

- Keep tightly coupled packages in one assignment and each package whole:
  splitting one across agents makes them negotiate a contract that only the
  plan should set.
- Two assignments that run at the same time never own the same file.
  Shared files that collide easily, such as lock
  files, generated code, registries, routing tables and migration numbering,
  belong to one owner or to assignments that run in sequence.
- Run dependent work in the plan's order. Run independent assignments in
  parallel only when the shared contract they build on is settled and
  committed or written into each prompt, and you've defined where to
  integrate and verify them together.
- Start fewer implementers than ready assignments when you can't review
  results as fast as they arrive: an unreviewed result is unverified work.

## 3. Choose where each implementer works

- **One implementer at a time** works in the session's own tree, where you
  can inspect its changes and nothing needs merging.
- **A performance package you build** goes in its own `git worktree add`,
  which you can reset without touching your own tree.
- **Implementers running in parallel**, or on a performance package, each
  get a separate working copy: start them with the Agent tool's
  `isolation: "worktree"`. A worktree-isolated subagent starts from the
  default branch unless the `worktree.baseRef` setting (from Claude Code
  2.1.133) is `"head"`, and even then it sees only committed, tracked files,
  so uncommitted work in the session's tree, an earlier package's included,
  is invisible to it unless its prompt holds it. A worktree left unchanged
  is cleaned up automatically; one with changes is kept, and the agent's
  result names its path and branch.

Use Claude Code's `general-purpose` agent as the implementer, or one the
project defines. Knackpack's own agents are report-only
reviewers.

## 4. Write each assignment as a contract

The implementer knows only what its prompt says, so every assignment states:

1. **Objective**: the outcome, and the package and requirement IDs it serves.
2. **Scope**: the behavior or components involved, and what is out of scope.
3. **Ownership**: the files and modules it may change; it reports anything
   else it needs changed instead of changing it.
4. **Context**: the relevant architecture, conventions, contracts, earlier
   packages' results, and the paths of the plan and intent record to read.
5. **Constraints**: what must not change, such as public contracts, security
   controls and compatibility; the repository's own rules, such as a project
   that forbids test code; and that it must not commit, push, start other
   agents, or loosen an assertion, threshold, timeout, snapshot or
   suppression to make a check pass.
6. **Acceptance criteria**: the package's completion criteria from the plan.
7. **Verification**: the exact commands or runs to perform, and what each
   should show; where acceptance needs the real app, the project's recorded
   run or verify recipe (`.claude/skills/run-*/`, `.claude/skills/verify/`).
   A test it adds counts once seen failing, on the base or a deliberate break
   in a scratch copy, since one never seen failing may test nothing.
8. **Reporting**: files changed, decisions it made and why, each check it
   ran with its command and result, each new test's first failing error
   line, its self-review of the diff against the acceptance criteria, and
   anything unresolved or blocked.

Ask it to stop and report, rather than force a way through, when a
central assumption proves false, the work grows beyond its scope, the change
would weaken a security control, a migration risks data loss, validation
can't exercise the behavior, or passing a check would mean weakening it.
Whenever one holds, stop the affected work and reassess it with the user,
continuing what's independent and safe.

Write assignments that can't be read two ways.

## 5. Coordinate while they work

Background subagents notify you when they finish; while you wait, build a
session package or review a finished one.

When an implementer reports a blocker, a contract that has to change or
scope that grew, decide it from the plan and the agreement: answer it, adjust
the affected assignments, or stop the affected work and ask the user when the
decision is theirs. Never let an implementer settle a requirement on its own.

To send work back, continue the same agent with SendMessage when its context
helps, or start a fresh one with a corrected contract when its context would
repeat the mistake.

## 6. Verify every result yourself

For each finished package, yours included, before marking it done (for
one you built, you are its implementer):

- Read the actual change, with `git status --porcelain` and `git diff` in the
  tree it worked in, new files included, not the summary in its report.
- Check every changed file against its ownership. Investigate any change
  outside it: have the implementer revert it, or accept it with a reason.
- Check the change against the acceptance criteria and the plan's approach,
  and look for what reports leave out: a requirement only partly met, error
  paths, removed or loosened checks, placeholder code, and changes that
  don't fit the repository's conventions or architecture.
- Rerun the decisive checks yourself, or confirm from their output that they
  ran against this revision. A claim that a test passed, a test that never
  runs, or a check run before the last edit isn't evidence.
- At least one deciding check must exercise the changed behavior and not be
  the implementer's, such as an existing test or the recipe's run: a wrong
  test can agree with wrong code, and a type check, linter or build decides
  no behavior.
- Accept a performance package only on a gain beyond the spread between
  runs, measured alike before and after; otherwise reset its worktree, never
  the session's tree, and log the attempt in `PLAN-status.md`, not the plan,
  which records what's built.
- Mark the package done in the plan only when its verification and
  completion criteria pass, naming the check that passed and each new test's
  first failing error line. Otherwise send it back with what failed, and
  record the attempt beside the package's status: its approach and failure
  signature, the failing check and its first error line.

The same approach failing with the same signature isn't a new attempt,
since a repeat isn't new evidence: send work back only with a changed
approach. After 2 failed attempts, or the limit the plan sets for the
package, start fresh, since patching a wrong approach makes the code worse:
an agent started only to diagnose, changing nothing, told to name the
assumption the attempts shared and the one observation that would differ if
it were false, then a new implementer given the plan, the attempt history
and that diagnosis. A fresh start abandons a
parallel implementer's own worktree, left unintegrated; in the session's
tree, which may hold the user's uncommitted work, it undoes nothing without
asking. If it fails too, stop that package, keep its diff and logs, and ask
the user.

## 7. Get independent review where the risk calls for it

An implementer's self-review and your diff review are enough for a small,
low-risk change. Get an independent review before accepting changes to
authorization, tenant isolation, sensitive data, money, migrations or other
irreversible effects, concurrency, public contracts, or code that is hard to
verify by running it.

Start the reviews the plan names for each package: approving the plan for
execution approved them. With knackpack installed, those are its reviewers.
If the risk calls
for a review the plan didn't name, ask the
user before starting it, and continue other work meanwhile. Give each
reviewer the change, saying where it is: the worktree's path and the
package's commits, or the files the package changed in the integrated tree,
since a reviewer otherwise reviews whatever is uncommitted or unpushed where
it starts. Give it the requirements as the paths of the brief, the plan and
the intent record, not the implementer's account or your conclusions, so its
judgment stays independent.

Resolve every Critical or High finding before accepting the work: send the
fix to an implementer, or record the user's decision to accept the risk.
When reviewers contradict each other or a finding is disputed, weigh the
evidence each gives; for a Critical or High finding still in doubt, offer an
independent check by `knackpack:adjudicator`.

## 8. Build session packages yourself

Build a session package as you'd brief an implementer to: within its
ownership, under section 4's constraints and stop conditions, with its
verification run, then check it under section 6 before marking it done.
While integrating, resolve conflicts and make small corrections no
assignment owns, saying which and why.

## 9. Integrate and accept

Bring parallel results into the session's tree one at a time, in dependency
order. For a worktree, collect its change with
`git -C <worktree> add -A && git -C <worktree> diff --cached --binary <start>`,
where `<start>` is the commit it started from, check it with
`git apply --check`, then apply it. If it doesn't apply, that's an
integration conflict, for you to resolve under section 8 or to send back.
Verify after each integration, not only at the end, so a break points at one
result.

When the user has asked you to commit, commit each package once it's
accepted, a worktree's result once it's integrated and verified, before the
next is integrated, so each can be reviewed and reverted on its own. Commit
only the files its diff changed, by path: `git add -- <new files>` for the
files it created, since a commit by path takes only files git already
tracks, then `git commit -m <message> -- <paths>`, which leaves the user's
other staged work out. Leave out any file that had changes at the baseline,
since a commit by path takes the whole file, the user's lines included.
Commit hooks run after you choose the files, and can reject the commit or
stage more:

- If a hook rejects it, unstage the new files (`git reset -q -- <new files>`)
  and treat what the hook reported as a failed check.
- Otherwise check what the commit holds
  (`git show --name-only --format= HEAD`). If it holds anything else, take it
  back with `git reset --soft HEAD~1` and then `git reset -q -- <paths>`,
  which leaves the user's work as it was, commit nothing more, since the hook
  would do the same again, and tell the user what the commit held.

Follow the repository's message style, never amend, skip hooks or push, and
note each commit beside its package's status.

When every assigned package is in:

- Run the plan's full verification on the integrated tree.
- Review the whole diff against the baseline for unintended changes,
  leftover debugging code and files nothing asked for.
- Check every requirement in the plan's coverage table against the evidence.
- Update the intent record's Built entries, if knackpack keeps one, from
  what passed.

Keep the plan honest throughout: record meaningful deviations, drop steps
the approach no longer needs, and don't hide scope growth inside a progress
update.

## 10. Report

End with:

- Completed, incomplete and blocked packages, kept apart, each with the check
  that decides it and the one its implementer didn't write.
- For a package needing the real app with no recorded recipe, a suggestion
  to run `/run-skill-generator`, not a silently skipped check.
- The files changed, the integrated revision you verified, and any commits
  you made, with each file you left out of them and why.
- The checks you ran yourself, with their results; label anything only an
  implementer reported, and anything still to run in a later environment.
- The reviews run, each with the snapshot its report names and the accepted
  changes made after it, which it didn't see, their unresolved findings, and
  any risk the user accepted.
- Which packages you built and which subagents built.
- Worktrees left on disk, by path; remove them only when the user says so.
- What wasn't done and needs the user's go-ahead, such as committing,
  pushing or deploying.

Never report a planned or delegated check as passed. Completing the plan
isn't security approval or permission to release.
