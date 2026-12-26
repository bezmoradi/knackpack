---
name: help
description: Answer which knackpack skill or agent fits what the developer wants to do and give the one prompt or command that starts it, without starting it. It holds a map of every skill and agent with when to use each and the close calls between neighbours, names the skills that start only when their command is typed, and reads knackpack's KNACKPACK_* switches to say when one changes the answer, such as intent tracking turned off. Start it only on request, as /knackpack:help. Not for doing the task itself, which the skill or agent it names does once the developer starts it.
argument-hint: "[question]"
disable-model-invocation: true
disallowed-tools: Edit, Write, NotebookEdit
---

# Help

Tell the developer which part of knackpack fits what they want and how to start it. **Start nothing**: no Skill or Agent call, no review, no edit, no plan. They asked which one fits, not for the work; a reviewer or skill started from here spends their time and tokens on a run they haven't chosen, and some, such as Orchestrate review or the code health reviewer, run long.

## Steps

1. **Read the switches.** Run `printenv | grep -E '^(EVAL_)?KNACKPACK_'` once. Nothing printed means every switch is at its default. A name with the `EVAL_` prefix counts as the plain name when the plain one is unset, since the hooks read it that way. If you can't run the command, answer for the defaults and say the switches weren't read, because a switch can turn off the very thing you'd recommend.
2. **Match the request against the map below,** not against what you remember of knackpack: names, commands and what starts on its own change between versions, and this file ships with the installed one. Read the project only when the answer depends on what it holds, such as which language reviewer fits a change; `git status --short` and `git diff --stat` are enough.
3. **Reply** with:
   - the one skill or agent that fits, and in a sentence why;
   - the prompt or command that starts it, in a code block, with their target filled in where they named one;
   - when a neighbour is a close call, the one difference that decides between them;
   - when a switch from step 1 changes the answer, which one, what it does here, and how to change it (the `env` block of `~/.claude/settings.json`, or a repository's `.claude/settings.local.json`).

   Nothing more: no tour of the rest. If two fit equally, ask the one question that decides. If nothing in knackpack fits, say so; Claude can do it without knackpack. With no question, list the map by group, one line each, and say which start only when typed.

## Map

Kinds: **(skill)** starts from its command, and Claude also starts it from plain words or on its own; **(command)** starts only when its command is typed, so Claude never suggests it unasked; **(agent)** is a report-only reviewer, started by asking for it by name, which saves its report to a file and replies with the path. Start an agent with a prompt of this form, naming what to review:

```text
Use the knackpack:<name> agent to review <the change, files or plan>.
```

### Before building

- `challenge-requirements` (skill): pressure-test a request, ticket or spec for gaps, conflicts and untestable criteria. Claude starts a short pass on its own before every change; `/knackpack:challenge-requirements <request>` writes the full requirements brief. Close call: a choice between technologies is Research.
- `research` (skill): a decision that needs evidence, such as adopting, replacing or upgrading a dependency, comparing options, or whether an approach scales: `/knackpack:research <question>`. Close call: a quick fact one source answers needs no skill.
- `plan-implementation` (command): `/knackpack:plan-implementation <change>` writes or revises a plan of small, ordered, verifiable work packages. Close call: building from the plan is Execute plan.
- `execute-plan` (skill): build from an existing plan, or a phase of a plan or PRD: `/knackpack:execute-plan <plan path> [packages]`, or "go ahead with the plan". It builds most packages itself and hands a subagent only work in another repository, really big work or packages run in parallel. Close call: a change with no plan, which Claude makes directly.
- `track-intent` (command): the session's record of what you and Claude agreed. The hooks load it at session start, so there's nothing to type; ask "What have we agreed so far?", or type `/knackpack:track-intent [status | continue <task> | stop]` to see it, pick up earlier work or stop, and at the start of a session where hooks are blocked.

### While building

- `css-engineering` (skill): writing or changing CSS; Claude starts it when it writes styles: `/knackpack:css-engineering <change>`. Close call: reviewing CSS already written is the CSS reviewer.
- `web-components-engineering` (skill): writing custom elements: `/knackpack:web-components-engineering <change>`. Close call: reviewing them is the Web Components reviewer.
- `typescript-engineering` (skill): writing TypeScript or JSDoc types, or whether a JavaScript project should adopt TypeScript: `/knackpack:typescript-engineering <change or question>`. Close call: reviewing types is the TypeScript reviewer.

### Explaining and writing

- `explain` (skill): plain English for a junior developer on what was just built in this conversation: `/knackpack:explain [more | that | decisions | topic]`, where `that` re-explains Claude's previous reply and `decisions` says what changed since your last message and lists what waits on you. Close call: how existing code works, which Claude answers directly.
- `visualize` (command): `/knackpack:visualize [html] <question>` draws a call path, data flow, who owns what, or what a change did, in the reply, or as a page with `html`. Close call: a diagram for a README or design doc is Write docs.
- `write-docs` (skill): write, update or review a README, ADR, design doc, runbook, API docs, PR description, changelog or CLAUDE.md: `/knackpack:write-docs <document>`. It also drafts a commit message you ask for. Close calls: committing or pushing is Claude Code's own commit steps; a typo fix or code comments need no skill.
- `create-issues` (skill): draft, publish or revise issues on GitHub, GitLab, Jira or Linear, and split work into parent and child issues: `/knackpack:create-issues [draft | publish | revise] [destination] [what]`. It only drafts until you say where to publish. Close call: commenting on, triaging or closing issues.
- `checkpoint` (skill): save the task's state before `/compact`: `/knackpack:checkpoint`. Close call: a write-up for someone else is Handoff.
- `handoff` (skill): a self-contained HANDOFF.md for another agent or person to review: `/knackpack:handoff [focus]`. Close call: a review here is a reviewer.
- `help` (command): this answer, `/knackpack:help [question]`.

### Production incidents

- `debug-incident` (command): `/knackpack:debug-incident <what failed, the evidence, the deployed revision>` diagnoses a production failure one step per run into ROOT-CAUSE.md and changes no code. Close calls: an ordinary bug, which Claude fixes directly; an active breach or leaked credential, which needs its own response first.
- `fix-incident` (command): `/knackpack:fix-incident`, once the diagnosis is CONFIRMED and you approve it, makes the smallest fix and reruns the reproduction; it never commits.
- `incident-review` (command): `/knackpack:incident-review` writes a blameless INCIDENT.md after the fix.

### Reviewing

- `orchestrate-review` (skill): every reviewer that applies to one target, merged into one triaged report: `/knackpack:orchestrate-review <target>`. It starts many agents and can use over a million tokens on a large code base. Close call: one reviewer, which you ask for by name.
- `adversarial-reviewer` (agent): try to break any change and prove each defect: hidden defects, agent-written code, production readiness, an author's claims. Close call: security-sensitive changes are the security reviewer.
- `security-reviewer` (agent): a security review, ASVS check or security plan, in mode plan, review, verify-fix or assess, or whether a plugin, skill, MCP server or hook is safe to install; assessing a whole system takes half an hour or more. Close call: a general hunt for defects is the adversarial reviewer.
- `architecture-reviewer` (agent): a design, plan, service split, integration or migration against its requirements. Close call: one interface or abstraction is the design pattern reviewer.
- `design-pattern-reviewer` (agent): whether one interface, wrapper, factory or named pattern fits its callers, how to structure a point of variation, or before simplifying one. Close call: a whole change checked for bloat is the slop reviewer.
- `slop-reviewer` (agent): what a change adds without a reason, such as pass-through layers, options nothing sets, copies of existing code, over-engineering. Close calls: one abstraction is the design pattern reviewer; defects are the adversarial reviewer; a whole code base is the code health reviewer.
- `code-health-reviewer` (agent): where a whole code base or subsystem is costly or risky to change, or whether it got better since a revision, in mode assess or compare. On a repository of about 700 files it took about 20 minutes. Close call: one change is the slop reviewer.
- `prevent-repeats` (command): `/knackpack:prevent-repeats [since a date or revision] [path or area] [a mistake you suspect]`, when the same kind of mistake keeps coming back, finds the mistakes made at least twice in the history and review comments and proposes a check that stops each; it changes nothing until you approve. Close calls: where a code base lacks checks is the code health reviewer; one failure's cause is Debug incident.
- `adjudicator` (agent): check one claim, such as a reviewer's serious finding, and whether a fix removes it. Some reviewers start it themselves; ask for it to check one finding.
- `go-code-reviewer` (agent): Go backend changes.
- `python-code-reviewer` (agent): Python services, workers, libraries and CLIs.
- `typescript-code-reviewer` (agent): TypeScript types, tsconfig, module resolution, declarations and package exports.
- `react-code-reviewer` (agent): React and Next.js code. Close call: how a running app looks and behaves is the UI reviewer.
- `ui-code-reviewer` (agent): visual quality, user experience, accessibility and responsive behavior of a front end.
- `css-code-reviewer` (agent): stylesheets against your browser targets.
- `web-components-code-reviewer` (agent): custom elements and the libraries built on them.
- `docker-reviewer` (agent): Dockerfiles, image builds and Docker Compose. Close call: Kubernetes and Helm are the Kubernetes reviewer.
- `kubernetes-reviewer` (agent): Kubernetes manifests, Kustomize overlays and Helm charts.
- `terraform-reviewer` (agent): Terraform, OpenTofu and Terragrunt.
- `database-reviewer` (agent): schema and data migrations, queries, transactions and Redis use.
- `opentelemetry-reviewer` (agent): OpenTelemetry instrumentation and Collector pipelines, or why telemetry is missing or costly.

## Switches

Each changes the answer only when it's set; say so whenever the component you'd recommend depends on it.

- `KNACKPACK_INTENT`: `off` means no intent record is kept and Track intent doesn't load, so "what have we agreed" has nothing to read. To track again, remove the switch, or type `/knackpack:track-intent` at the start of a session, which then runs without the hooks' reminders and checks.
- `KNACKPACK_CHALLENGE`: `off` means Claude doesn't start Challenge requirements on its own and the challenge rules don't load; it runs only as `/knackpack:challenge-requirements`.
- `KNACKPACK_DOCS`: `repo` means the requirements brief, the plan, ROOT-CAUSE.md and INCIDENT.md are also committed under `.knackpack/<task>/`, and Fix incident needs the diagnosis committed first. Knackpack won't commit them when the repository's own settings may set the switch.
- `KNACKPACK_TURN_CHECK`: `off` means Claude isn't sent back at a turn's end to run the project's checks after editing code.
- `KNACKPACK_COMPACT_GATE`: `on` stops a typed `/compact` until `/knackpack:checkpoint` has saved one; `/compact skip-checkpoint` goes ahead once without.
- `KNACKPACK_COMPACT`: `off` turns off the instructions that make a compaction's summary keep what Claude found out.
- `KNACKPACK_CONTEXT`: `off` turns off the warnings at 400,000 and 500,000 tokens.
- `KNACKPACK_UPDATE_CHECK`: `off` turns off the notice of a newer knackpack, as do Claude Code's `DISABLE_UPDATES`, `DISABLE_AUTOUPDATER` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`.
- `KNACKPACK_REPLY_CHECK`: `off` stops checking each agent's verdict and findings lines.

When unset, the intent, challenge, context and update hooks run only in sessions someone attends, not in headless `claude -p` runs or Agent SDK apps; `on` runs them there too. The turn check, compaction focus and reply check run in both.
