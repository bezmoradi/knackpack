# Changelog

Each knackpack release, newest first. Each one starts with a heading `## <version> (<date>)`, and an entry that breaks the public interface starts with **Breaking:** and says what users need to do. Installed copies of knackpack read this file at session start to tell their users what changed since their version, so keep its headings in that form. Entries before 0.37.0 are the titles of their release commits.

## 0.45.1 (2026-12-27)

- Nothing changes in what the plugin does, and no reply line, heading or file name programs read changes.
- For maintainers: the rules for changing knackpack move from `.claude/CLAUDE.md` to `AGENTS.md`, which most coding agents read. It links the rules for one part, in `hooks/`, `scripts/`, `.github/` and `docs/agents/`. `scripts/check-files.sh` refuses a `CLAUDE.md` or a `.claude/` folder. ([#134](https://github.com/bezmoradi/knackpack/issues/134))
- For maintainers: a Claude Code session no longer turns on the Git hooks, and `scripts/prompt-audit.sh --ensure` is gone. Run `sh scripts/prompt-audit.sh --install` once in each clone. ([#134](https://github.com/bezmoradi/knackpack/issues/134))
- For maintainers: git worktrees go in `.worktrees/`, which git ignores. ([#135](https://github.com/bezmoradi/knackpack/issues/135))

## 0.45.0 (2026-12-25)

- Claude Code now refuses the file-editing tools to `/knackpack:help`, from when you type it until that turn ends. Before, only its instructions kept it from editing. A request to change a file in the same message as `/knackpack:help` therefore needs a message of its own. ([#117](https://github.com/bezmoradi/knackpack/issues/117))
- `docs/trust-boundary.md` lists the tools each skill and agent can use and those it's denied. A check keeps the list in step with their files.
- `docs/cost-and-models.md` says how much text the descriptions add to every session, and a check stops that total from growing past a limit.
- No reply line, heading or file name changes.
- For maintainers: Dependabot looks for new versions every three months instead of every week, so a security fix may need an update by hand. ([#129](https://github.com/bezmoradi/knackpack/issues/129))

## 0.44.6 (2026-12-24)

- Nothing changes in what the plugin does.
- For maintainers: `docs/development.md` describes the Actions policy that the required check `Workflow guard` needs to start, and how to create it. ([#131](https://github.com/bezmoradi/knackpack/issues/131))

## 0.44.5 (2026-12-23)

- Nothing changes in what the plugin does, and no reply line, heading or file name changes.
- For maintainers: `scripts/verify.sh` replaces `scripts/check.sh`. It runs one script for each check, goes on after a failure and says which checks couldn't run. `--fast` and `KNACKPACK_LINTERS` are gone: run one check's script instead. The linters' versions are in `scripts/lint.sh`, with the version of Claude Code that CI uses, and secrets are looked for in every commit. ([#128](https://github.com/bezmoradi/knackpack/issues/128), [#115](https://github.com/bezmoradi/knackpack/issues/115))
- For maintainers: Claude reviews a pull request only when the maintainer asks for it in a comment. From then on the merge is blocked until a review of the latest commit passes, or the maintainer dismisses the block. The required checks are now `Static checks`, `Plugin`, `Linked issue` and `Workflow guard`. The Git hooks are in `.githooks/`, and the checks on macOS run there before a push instead of on GitHub. ([#123](https://github.com/bezmoradi/knackpack/issues/123))

## 0.44.4 (2026-12-23)

- Nothing changes in the plugin. For maintainers: `docs/development.md` and the `Claude approval` check no longer explain how to take in a pull request from a fork. Both now point to `CONTRIBUTING.md`, which says the project accepts issues, not pull requests.

## 0.44.3 (2026-12-23)

- The project accepts issues, not pull requests. The new `CONTRIBUTING.md`, linked from the README, says how to report a bug or suggest an idea or an improvement. ([#122](https://github.com/bezmoradi/knackpack/issues/122))

## 0.44.2 (2026-12-23)

- Nothing changes in what the plugin does. The hooks, scripts, eval fixtures and workflows no longer carry comments; what they explained and the code can't show is in the new page `docs/script-notes.md`.
- For maintainers: `scripts/no-comments.sh` fails on a comment, a lint suppression or a file type it can't read, in `scripts/check.sh` and in the pre-push hook, which runs it before the paid checks. In this repository, mentioning Claude in an ordinary issue or pull request comment no longer starts it; reviews, review comments and new or newly assigned issues still do.
- No reply line, heading or file name changes.

## 0.44.1 (2026-12-23)

- The hooks, `scripts/review-scope.sh` and `scripts/trigger-gate.sh` check that a folder or file is yours with POSIX `find -user` instead of the shell's `test -O`, which POSIX doesn't define, so they no longer rely on a shell having it. What they accept and refuse stays the same.
- No reply line, heading or file name changes.

## 0.44.0 (2026-12-07)

- A reviewer or adjudicator given one commit's ID now reviews that commit against its first parent, even when it isn't on the checked-out branch. Before, `scripts/review-scope.sh` took the commit as the base to compare the checkout with, so a commit from another branch or worktree came out as an empty change and the reviewer looked at your last commit instead. A root commit is compared with the empty tree, and a merge commit with its first parent, which the report says. ([#111](https://github.com/bezmoradi/knackpack/issues/111))
- **Breaking:** a commit's ID named as a reviewer's target no longer means the base to compare your work with. To compare with a commit, name a range such as `abc1234..`, which covers committed work. A branch or tag, a hex name that is one included, and an expression such as `HEAD~2` still mean the base.
- `review-scope.sh` prints two new values: `snapshot_source=commit` and `base_source=parent`.
- No reply line, heading or file name changes.

## 0.43.0 (2026-12-03)

- Orchestrate review no longer starts a fixed set of reviewers. The adversarial reviewer still runs every time; every other reviewer runs only when the change touches its area, which Claude judges from the target's files and diff rather than from file names alone, so a small change no longer pays for five or more reviewers it gives nothing to do. When Claude can't tell whether a reviewer applies, it starts it, and you can still name reviewers to add or leave out. Before, the architecture and security reviewers ran on every target, and the slop and design pattern reviewers on every change with code.
- Orchestrate review's adjudicator check is now stated as mandatory: every merged Critical, High or blocking finding is checked once, whichever reviewers ran, the adversarial reviewer alone included.
- **Breaking:** in the reviewer catalog, `agents/catalog.json`, only `adversarial-reviewer` now has `appliesTo.always: true`. `architecture-reviewer`, `design-pattern-reviewer`, `security-reviewer` and `slop-reviewer` have `always: false` and an `alsoWhen` sentence instead, and the slop and design pattern reviewers lose their `except`. The format is still `knackpack-catalog/1`. A program that starts every reviewer marked `always` now starts only the adversarial reviewer; to keep running the other four on every target, start them by name.
- Execute plan now builds most packages itself instead of handing every change, a one-line fix included, to a subagent. A package goes to a subagent only when it changes another repository or files outside the working directory, when it's really big (a new module or subsystem, a large rewrite or a large area of code the session hasn't read, with several hundred changed lines as a rough guide), or when it runs in parallel with another package. How many components a package touches doesn't count. Packages Claude builds still get the reviews the plan names for risky areas and a deciding check their author didn't write, and you can still ask for "subagents implement". This uses fewer tokens and less time, at the cost of no independent implementer on the packages Claude builds itself.
- Plan implementation marks each package's builder, `session` or `subagent`, by the same test, so you see who builds what when you approve the plan.
- The commands in the README and the pages under `docs/` no longer start with `$ `, so GitHub's copy button copies a command you can paste and run.
- No reply line, heading or file name changes.

## 0.42.0 (2026-11-28)

- **Breaking:** `/knackpack:explain that` and `/knackpack:explain decisions` now start two new modes instead of explaining a topic by that name. To explain something called "that" or "decisions", use more words or quotes, as in `/knackpack:explain the decisions module` or `/knackpack:explain "decisions"`.
- New command `/knackpack:prevent-repeats` finds the mistakes your project has made at least twice, in its git history, review comments and this session, and proposes the strongest check that stops each, shown failing on a past mistake in a throwaway worktree. It changes nothing until you approve, then hands the checks to Execute plan.
- New command `/knackpack:help [question]` names the skill or agent that fits what you want to do and what to type to start it, without starting anything, and says when one of your `KNACKPACK_*` switches changes the answer.
- Prevent repeats and Help start only when you type them, like Plan implementation, Visualize and the three incident commands.
- `/knackpack:explain that` re-explains Claude's previous reply: the premise it skipped, its terms and its conclusion. `/knackpack:explain decisions` says what changed while you were away and lists every decision waiting on you, with a recommendation for each.
- Every reviewer now reads `SECURITY.md` as your security policy and `REVIEW.md` as rules for reviews, which can raise a finding's severity but never lower it. Reviewing a GitHub pull request with no requirements given, a reviewer checks the change against the issues it closes.
- The security reviewer can check a Claude Code plugin, skill, MCP server or hook before you install it, without running any of it, and blocks one that would send credentials or your files off the machine. It also blocks an AI agent in CI that reads outside text while holding write tokens or secrets. Its instructions are about 2,600 tokens longer.
- The slop reviewer has notes for Rust and Python, stops calling a run-time check redundant in JavaScript nothing type-checks, and warns at the top of its report when a change is in a language it has no notes for.
- The adversarial reviewer's passing reports name the facts the pass rests on and how each was established.
- The challenge rules have Claude show a bug failing before fixing it and passing after, or call the fix unverified, check each review comment against the code before acting on it, and offer to record your ruling on a review finding in `REVIEW.md` so reviewers stop raising it. They add about 400 tokens at session start and after each compaction.
- Challenge requirements has a full challenge, for a plan or requirements you ask to pressure-test: questions in numbered rounds, each with a recommended answer, until no decision is left assumed. Ordinary requests still get the short challenge, and Track intent asks at most three questions at a time.
- Execute plan accepts a package only with a new test seen failing, a deciding check its implementer didn't write, and, for a speed-up, a gain larger than the noise between runs. It uses your project's run or verify recipe when there is one.
- Debug incident raises a flaky failure's rate before diagnosing it, checks whether the bug is already fixed on the branch fixes land on, says where the fix belongs, and continues a `ROOT-CAUSE.md` at a path you name. Fix incident proposes taking an existing fix instead of writing a competing one.
- Write docs drafts commit messages, with a body that says why, and never commits; its ADRs, PR descriptions and document reviews say more about whether a change can be undone and what the history shows. Create issues describes behavior rather than line numbers, and TypeScript engineering fixes type errors instead of silencing them.
- Visualize's pages are light-themed and drawn by Mermaid 12.4.0 instead of hand-drawn SVG. Opening one makes one network request, to cdn.jsdelivr.net for that pinned Mermaid file, which the browser runs only if it matches its SRI hash, and nothing else on the page loads or runs. Without network, a page shows the question, the answer, the tables and each diagram's Mermaid definition as text.
- On a page's flowchart, hovering over or tabbing to a box highlights the paths through it, a click pins its `path:line` and detail beside the diagram, and buttons zoom. A page about a change draws before and after, each changed part marked `+ added`, `− removed` or `± changed`. Its one light palette meets WCAG contrast, which `scripts/check.sh` measures.
- With `html` and no topic, Visualize's reply names the topic it chose, and an order it recommends, such as which branch to merge first, is a numbered suggestion, never arrows.
- The README is now a short page: what knackpack is, how it works, how to install and update it, and a first thing to try. Everything else it held moved, unchanged, to pages under `docs/`, which the README lists; links to its old sections need the new page. `docs/settings.md` lists every `KNACKPACK_*` setting with its default, what it changes and whether a repository's own settings may set it.
- For maintainers: 76 new eval cases, not run yet, bring the suite to 350, and three Visualize page cases check the new page rules. What each case checks moved from the README to `docs/evals.md`. The pre-push hook runs `origin/main`'s copies of the prompt audit and the trigger gate, so a branch can't change what judges its own push; the audit caps each file by its size, from $2 to $8, and stops when the caps add up to more than `KNACKPACK_AUDIT_MAX_USD` (default $12), which replaces `KNACKPACK_AUDIT_MAX_FILES`; and the gate keeps each run's trace and has `--rerun <component> <N>`, a second look the maintainer starts. Branches combined before a pull request carry change notes in `.changes/` instead of a version bump, checked with `sh scripts/check.sh --notes-branch`, and the default check fails while any note is left. `sh scripts/eval-picker.sh` prints the eval commands that cover a change, without running any.

## 0.41.0 (2026-11-27)

- A new command, `/knackpack:visualize [html] [topic or question]`, answers a question about code or a design with the smallest accurate visual: a call path, a request or data flow, who owns which state, what a change did, or a current design beside a proposed one. It starts only when you type it, never on its own. It reads the code first and names the file or symbol behind each part it draws, and where one drawing mixes kinds of evidence, it labels parts Observed, Inferred, Proposed or Unknown. When a sentence answers the question, such as a yes-or-no question, it answers in prose and says why there's no drawing.
- It draws in the reply. With `html`, or words such as "as a page" or "in HTML", it instead writes one self-contained HTML page, with no script and nothing loaded from the network, into a private temporary folder, never your repository, and replies with its path and the command to open it; it opens nothing itself. It edits no project file and never copies a secret's value into the reply or the page.
- Visualize is a trial: a later release may remove it if it doesn't prove useful. Removing it would then be a breaking change to the command list, marked **Breaking:** here. Nothing that exists changes in this release.
- For maintainers: 16 eval cases cover it, 11 for development (`visualize-dev`) and 5 held out (`visualize-holdout`), run with `--ablation none` since the command exists only with the plugin. The README's Limitations give their results.

## 0.40.2 (2026-11-26)

- Nothing changes in the plugin. The installed copy no longer includes a `.knackpack/` folder, which 0.40.1 shipped holding the requirements brief for one of the maintainer's tasks.

## 0.40.1 (2026-11-26)

- Nothing changes in the plugin. For maintainers: twenty new `trigger` eval cases give each of the 22 skills and agents that lacked one a realistic request that should start it and a similar one that shouldn't, so `evals/trigger-gaps.txt` now lists none and every skill and agent Claude may start on its own is covered. Most quiet cases are change requests in a reviewer's field, such as adding a healthcheck to a Compose file, where no reviewer should start. The Orchestrate review case lists no Agent tool, so it checks that the skill is chosen without starting every reviewer. The new cases haven't run yet.

## 0.40.0 (2026-11-21)

- Requirements briefs now have a format a program can check, `knackpack-requirements/1` (#98). Every brief Challenge requirements writes has the line `knackpack-requirements/1`, gives each requirement as a heading such as `#### REQ-01: <text>` followed by an `Acceptance:` line, and ends each open question's line with `Blocking: yes` or `Blocking: no`, or says `- None.` when there are none. Its short form, which writes no brief, is unchanged.
- Plan implementation checks a brief before planning from it. When a question blocks, it stops and names the blocking questions, and plans only once you've answered them or tell it to plan around them. When the brief breaks the format, such as a requirement with no `Acceptance:` line, it stops and names the problem and its line. A brief written before 0.40.0 is planned from as before, and Claude says it wasn't checked. Execute plan runs the same check when you hand it a brief instead of a plan.
- The check is `scripts/requirements-check.sh <file>`, which changes nothing and prints one line: `ready` (exit 0), `blocked` and the blocking questions' IDs (1), `invalid:` and the reason, with its line number (2), `none` for a brief in the older format (3), or `error:` and the reason when it's run wrongly or can't read the file (4). The format and these lines are new public interface, described in the README under "Reading knackpack from a tool" and in full in `docs/requirements-format.md`; no existing part of knackpack's public interface changes meaning.
- Challenge requirements, Plan implementation and Execute plan were tightened to fit their new rules under Claude Code's size limit for skills. Some examples are gone, as are sentences that repeated rules stated elsewhere in the same skill. Pull request #99 lists each one. One instruction, that Plan implementation says why it keeps coupled changes together, was kept.
- A brief that starts with a UTF-8 byte-order mark, as some Windows editors save it, is read as if the mark weren't there.
- Plan implementation, when it keeps changes together in one package because a step between them would be broken or unsafe, says why.
- Challenge requirements' brief now says, in its handoff, that every knackpack reviewer given the requirement IDs reports on each one, as reviewers have done since 0.35.0, not only the adversarial reviewer.

## 0.39.1 (2026-11-20)

- Nothing changes in the plugin. For maintainers: the pre-push hook is one line that hands over to `scripts/prompt-audit.sh --hook`, which now runs the trigger gate itself after the audit passes, so a hook installed by any release runs every pre-push check without reinstalling. In a clone of this repository, the repository's own `.claude/settings.json` installs the hook at session start, or updates knackpack's older one, and leaves a pre-push hook that isn't knackpack's alone; a fork's clone gets nothing, since the hook spends on the account of whoever pushes.

## 0.39.0 (2026-11-20)

- At the end of a turn that edited a file other than a document (`.md`, `.mdx`, `.markdown`, `.rst`, `.adoc` or an intent record) after the last Bash or PowerShell command it ran, or that ran no command, Claude is sent back once to run your project's checks that cover those files, such as its tests, build, type check or linter, or to say why there are none (#95). It's on by default, in headless `claude -p` runs, CI and evals too, and with `KNACKPACK_INTENT=off`; in a headless run, a send-back costs one more model turn. It writes nothing. Set `KNACKPACK_TURN_CHECK=off` to turn it off, or `EVAL_KNACKPACK_TURN_CHECK=off` in an eval case.
- When a knackpack agent's reply is missing its last line, `knackpack-verdict/1: pass` or `knackpack-verdict/1: block`, or, from any agent but the adjudicator, the `knackpack-findings/1:` line before it, or either is malformed, a new hook sends the reply back to the agent once to fix them. Whenever it can't tell, the reply goes through as it is. It keeps one empty marker per agent it sent back in `~/.local/state/knackpack/reply-check` and deletes those untouched for 30 days. Set `KNACKPACK_REPLY_CHECK=off` to turn it off.
- Orchestrate review saves each reviewer's reply beside its report and checks the verdicts with `scripts/review-coverage.sh`: while any reviewer lacks a valid verdict line, it doesn't call the review complete.
- Every reviewer resolves the review's target, base and snapshot with `scripts/review-scope.sh`, so reviewers run together read the same snapshot against the same base. On a GitHub remote it asks `gh` once whether `origin` is a fork. A reviewer that can't run it follows the protocol's steps by hand, as before; in a headless run, allow reviewers Bash, as with `--allowedTools Bash`, since a narrower `Bash(sh:*)` wasn't enough in testing.
- With `KNACKPACK_DOCS=repo`, `scripts/commit-docs.sh` refuses a task document that holds a common secret shape, such as an authorization header's credential, a private-key block, or a GitHub, AWS, Slack, Stripe live or Anthropic key, and takes back a commit whose hooks or filters added one. It names each kind and line, never the value. It matches only those shapes, so it can't prove a document clean.
- Execute plan records each failed attempt at a package beside the package's status, in the plan file or, for a committed plan, `PLAN-status.md`: its approach, the failing check and its first error line. A repeat that fails the same way isn't a new attempt. After 2 failed attempts, or the number the plan sets, it starts fresh with an agent that only diagnoses, and if that fails too, it stops the package and asks you. It never undoes your own uncommitted work without asking.
- Handoff groups a large change's files into review slices in dependency order, each marked a behavior or a structure change, with where they meet. It never rewrites history to match them.
- Six instructions in Challenge requirements, Execute plan and Research now say what to do instead of what not to do; their behavior isn't meant to change.
- For maintainers: `evals/consistency.sh` and the `consistency` eval cases measure how consistent repeated runs are, `scripts/check.sh` requires trigger cases for every skill and agent Claude may start that `evals/trigger-gaps.txt` doesn't list, and the prompt audit's pre-push hook also runs `scripts/trigger-gate.sh` on changed descriptions. Reinstall the hook with `sh scripts/prompt-audit.sh --install`.

## 0.38.1 (2026-11-20)

- `/knackpack:debug-incident`'s description no longer promises ranked hypotheses. Its root-cause step lists every hypothesis and rules each out with evidence, and it never ranked them. What the command does is unchanged.

## 0.38.0 (2026-11-20)

- Three commands for a production incident, so a fix never starts before its cause is shown (#89). `/knackpack:debug-incident` does one step per run, triage, then a reproduction at the deployed revision that fails, then ranked hypotheses and a test that tells them apart, and saves each to `ROOT-CAUSE.md`, whose Status ends `CONFIRMED`, `UNCONFIRMED` or `BLOCKED`. It changes no code, keeps secrets and personal data from your logs out of what it writes, and works in a separate git worktree on an `incident-<task>` branch when your checkout isn't the deployed revision or has uncommitted work. `/knackpack:fix-incident` refuses unless the diagnosis is `CONFIRMED` and approved, by you in the session or by a tool that passes the approved file's SHA-256 in `KNACKPACK_INCIDENT_APPROVED_SHA256`, then makes the smallest fix, reruns the reproduction and assesses rollback, without committing. `/knackpack:incident-review` writes a blameless `INCIDENT.md`. None of them starts on its own.
- With `KNACKPACK_DOCS=repo`, `.knackpack/<task>/ROOT-CAUSE.md` and `.knackpack/<task>/INCIDENT.md` are committed the way briefs and plans are, one commit per revision. Their paths, headings and Status words, and the approval variable, are new public interface; nothing existing changed.
- The adversarial and slop reviewers judge an incident fix, a change that adds or changes a `ROOT-CAUSE.md` or that you say fixes an incident, by whether it removes the cause, its regression risk, blast radius and rollback first, and report anything beyond the cause.
- A reviewer that can't run commands now writes its `knackpack-coverage/1` and `knackpack-finding/1` lines itself, in the same form the count command prints, where before it left them out. With a shell nothing changes. A program reading replies may now get those lines from such a reviewer, so it should check each one and drop one that's malformed, as it already should.

## 0.37.1 (2026-11-20)

- The README and `.claude/CLAUDE.md` say that `main` also requires the `Claude review` check, as the ruleset now does (#90). Nothing in the plugin changes.

## 0.37.0 (2026-11-20)

- At the start of each session, knackpack tells you when a newer version is out, gives the commands to update, and Claude opens its first reply with a summary of what changed since your version. It checks this file on GitHub with one request, waiting at most 3 seconds and showing nothing when it can't connect. `KNACKPACK_UPDATE_CHECK=off` turns it off, and so do Claude Code's own `DISABLE_UPDATES`, `DISABLE_AUTOUPDATER` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` (#87).
- This changelog.

## 0.36.0 (2026-11-20)

- A code-health reviewer that assesses a code base and compares it with an earlier revision (#86).

## 0.35.0 (2026-11-17)

- Reviewers check claims themselves and report each requirement's coverage (#84).

## 0.34.0 (2026-11-17)

- An opt-in gate before /compact, one question per llm grader, and every open issue closed (#82).

## 0.33.1 (2026-11-17)

- Grade the findings and verdict lines a push gate reads (#81).

## 0.33.0 (2026-11-16)

- Keep the agreed way of working in front of Claude after compaction (#78).

## 0.32.2 (2026-11-15)

- Tell the user to keep a copy of the plan (#76).

## 0.32.1 (2026-11-15)

- Name the glob characters reviewers must quote (#72).

## 0.32.0 (2026-11-15)

- A reviewer catalog and one machine line per finding (#71).

## 0.31.0 (2026-11-15)

- Intent hook notices that say how to fix, hand-back turns that keep their baseline, and a checkpoint reply that says to wait (#70).

## 0.30.0 (2026-11-14)

- Plan builds go straight to Execute plan (#69).

## 0.29.2 (2026-11-14)

- Globs through find, and the four-line reply whatever the brief asks (#68).

## 0.29.1 (2026-11-14)

- Reviewers start no agent but the adjudicator (#67).

## 0.29.0 (2026-11-14)

- Separators that survive zsh, macOS head -0, and plan work handed to Execute plan (#66).

## 0.28.1 (2026-11-14)

- Recognise subagent hand-backs as the hook receives them (#63).

## 0.28.0 (2026-11-14)

- Fixes from a field report on 0.25.0 and 0.26.0 (#61).

## 0.27.0 (2026-11-13)

- Prompt audit before a push, and every audit finding resolved (#58).

## 0.26.0 (2026-11-13)

- Findings line, committed documents, compaction focus (#56).

## 0.25.0 (2026-11-12)

- Execute-plan orchestrates implementation through subagents (#50).

## 0.24.0 (2026-11-08)

- End every reviewer's reply with a machine-readable verdict line (#49).

## 0.23.1 (2026-11-07)

- Run the hooks in background sessions (#47).

## 0.23.0 (2026-11-05)

- TypeScript specialist (#44).

## 0.22.0 (2026-11-05)

- CSS and Web Components specialists, and Go reviewer traps (#42).

## 0.21.0 (2026-11-05)

- Remove Software Factory, keeping the skills, agents and three hooks (#40).

## 0.20.1 (2026-11-02)

- Software Factory: push gate, execution path and a scroll area beside the conversation (#36).

## 0.20.0 (2026-11-02)

- Software Factory: tabs, status bar, terminal-style tool rows, and the pasted-image fix (#33).

## 0.19.1 (2026-11-01)

- Software Factory: themes, text size, image paste and the terminal's permission choices (#31).

## 0.19.0 (2026-11-01)

- Software factory plugin and factory page fixes (#29).

## 0.18.0 (2026-11-01)

- Challenge rules, context warning and the software factory page (#26).

## 0.17.0 (2026-10-31)

- Skill-writing rules, React and OpenTelemetry reviewers, review rules from outside skills, and track-intent fixes (#24).

## 0.16.2 (2026-10-31)

- CLAUDE.md: keep the README banner's last line in step with the merge gate (#21).

## 0.16.1 (2026-10-31)

- README: restore the banner's Merged badge, with a true approval line (#23).

## 0.16.0 (2026-10-31)

- Docker, Kubernetes, Terraform and database reviewers, and OpenTelemetry and Create issues skills (#18).

## 0.15.0 (2026-10-30)

- Fixes from three field reports: reviewers' report files, orchestrate-review and intent tracking (#16).

## 0.14.0 (2026-10-30)

- Fixes from knackpack's review of itself and its field reports, and Claude's review blocks on every problem (#14).

## 0.13.3 (2026-10-30)

- The merge gate binds everyone, and Claude reviews Dependabot's pull requests (#11).

## 0.13.2 (2026-10-30)

- Follow-ups from Claude's review of #7, and the linter install on Ubuntu 26.04 (#9).

## 0.13.1 (2026-10-30)

- Pull requests merge only after Claude approves, with linters and pinned updates in CI (#7).

## 0.13.0 (2026-10-30)

- Intent tracking without false missed-update messages from subagents, queued messages and other kinds of record (#4).

## 0.12.0 (2026-10-30)

- Orchestrate review runs every reviewer together, and fixes from an adversarial review of the code base.

## 0.11.0 (2026-10-30)

- A security reviewer with OWASP coverage beyond ASVS, a Python code reviewer, and intent-tracking fixes.

## 0.10.0 (2026-10-30)

- A slop reviewer reports what a change adds without a reason, and the Go reviewer grades dead code by evidence.

## 0.9.0 (2026-10-29)

- The Go reviewer checks naming and package layout, and reviewers name their report files.

## 0.8.1 (2026-10-29)

- A design pattern reviewer, intent tracking without false nags, and stricter pre-publish checks.

## 0.7.1 (2026-10-29)

- Intent tracking sees every record update and keeps its "Noted:" lines.

## 0.7.0 (2026-10-29)

- Reviews passed on in full, safer handling of checked-out pull requests, and saved files that carry over.

## 0.6.0 (2026-10-28)

- Reviewers flag steering attempts, fewer false alarms, and a behavior eval suite.

## 0.5.1 (2026-10-28)

- Reviewers keep git's diff programs off for blame and log too.

## 0.5.0 (2026-10-28)

- Safer reviews and intent tracking, one severity scale, and an assess mode.

## 0.4.0 (2026-10-27)

- Reviewers save their report to a file and reply with its path.

## 0.3.3 (2026-10-27)

- Show wrapped assumptions in full in the intent reminder.

## 0.3.2 (2026-10-27)

- Remind Claude of its unconfirmed assumptions with every message.

## 0.3.1 (2026-10-26)

- Have the handoff's reviewer write its review to a file.

## 0.3.0 (2026-10-25)

- Add write-docs and research skills.

## 0.2.2 (2026-10-24)

- Replace a changed glossary meaning instead of adding a second entry.

## 0.2.1 (2026-10-24)

- Fix intent tracking's glossary handling and folder cleanup.

## 0.2.0 (2026-10-24)

- Add track-intent, which keeps a running record of what was agreed.

## 0.1.0 (2026-10-24)

- Add knackpack: five Claude Code skills and six report-only review agents.
