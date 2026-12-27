# Local Development

The repository layout:

```text
knackpack/
├── AGENTS.md              # the rules for changing knackpack, and where the rules for one part are
├── .claude-plugin/
│   ├── marketplace.json   # makes the repo installable as a marketplace
│   └── plugin.json        # the plugin's name, version and metadata
├── .github/
│   ├── claude-review.md   # how Claude reviews a pull request here
│   ├── dependabot.yml     # quarterly updates of the pinned actions
│   ├── zizmor.yml         # turns off two audits that ask for comments, and one for two workflows
│   ├── rulesets/main.json # what main requires before a merge
│   └── workflows/
│       ├── ci.yml                 # Static checks and Plugin
│       ├── claude-code-review.yml # Claude's review of a pull request, when the maintainer asks
│       ├── pull-requests.yml      # Linked issue
│       └── workflow-guard.yml     # asks for the maintainer's label on a change to the checks
├── .githooks/             # what git runs before a commit and before a push
├── agents/                # one Markdown file per agent
├── docs/                  # the documentation, with the rules that cover several folders in docs/agents/
├── evals/                 # behavior evals for claude plugin eval
├── hooks/                 # hooks.json and the scripts for Track intent and the turn check, the challenge rules, the context warning, the compaction focus, the update notice and the reply check
├── scripts/
│   ├── check-*.sh         # one check each, named for what it covers
│   ├── commit-docs.sh     # commits a brief or plan when KNACKPACK_DOCS=repo asks for it
│   ├── eval-picker.sh     # prints the eval commands that cover a change
│   ├── eval-table.awk     # reads the eval table for eval-picker.sh and check-docs.sh
│   ├── incident-check.sh  # decides for Fix incident whether a fix may start
│   ├── lint.sh            # one static check by name, with the linters' versions
│   ├── no-comments.sh     # fails on a comment or a lint suppression in any file
│   ├── prompt-audit.sh    # audits changed skills and agents with /doctor prompt-audit before a push
│   ├── repo-settings.sh   # tells whether a repository's own settings may set a variable, for commit-docs.sh and incident-check.sh
│   ├── requirements-check.sh # checks a requirements brief before anyone plans from it
│   ├── review-coverage.sh # checks that every reviewer Orchestrate review started gave a verdict
│   ├── review-protocol.md # the one source of the agents' shared review protocol
│   ├── review-scope.sh    # resolves each review's snapshot and base the same way
│   ├── sync-protocol.sh   # copies that source into every agent
│   ├── sync-tools.sh      # writes the table of every skill's and agent's tools into docs/trust-boundary.md
│   ├── trigger-gate.sh    # checks, after the audit, that a changed description still starts its skill or agent
│   └── verify.sh          # runs every check, before publishing
└── skills/                # one folder per skill, each with a SKILL.md
```

The marketplace installs the repository root as the plugin, so every file at the root ships to every user, and the hooks run at every session start, message, file edit and turn end for everyone who installs it. Read the rules in [`AGENTS.md`](../AGENTS.md) before you change anything.

To try your changes without installing anything, start Claude Code with the plugin loaded from your clone:

```text
git clone https://github.com/bezmoradi/knackpack.git
claude --plugin-dir ./knackpack
```

To see what the session-start hook prints without starting a session, feed it an event by hand from the same folder:

```text
printf '{"session_id":"test","source":"startup"}' | sh knackpack/hooks/track-intent.sh rules
```

All nineteen agent files end with the same "Review protocol" section, copied from `scripts/review-protocol.md`. Edit that file, never an agent's copy, then copy it into the agents:

```text
sh knackpack/scripts/sync-protocol.sh
```

The table of tools in [Trust Boundary](trust-boundary.md#tools-each-skill-and-agent-gets) is generated from the frontmatter. After you add a skill or agent, or change its `tools`, `disallowedTools` or `disallowed-tools` line, write it again; `scripts/check-docs.sh` fails while it's out of date:

```text
sh knackpack/scripts/sync-tools.sh
```

To have Claude Code's `/doctor prompt-audit` (2.1.283 or later) check every skill, agent, `AGENTS.md`, page in `docs/agents/` and `scripts/review-protocol.md` you change before it's pushed, turn on the Git hooks in `.githooks/`, once in each clone. The audit needs jq and a signed-in `claude`:

```text
sh knackpack/scripts/prompt-audit.sh --install
```

It audits each changed file as committed, one headless run each, up to four at a time, on your account and a minute or two per run. Each run is capped by the file's size, at $0.05 per 1,000 bytes, from $2 to $8, and the audit prints each cap and their sum before it starts. An agent whose only change is in its copy of the review protocol is skipped. A finding the audit rates high-confidence stops the push and is printed with the path of the full report; lower-confidence findings are only reported. A file version's result is kept in `.git/knackpack-prompt-audit/` and isn't audited again, so pushing it again is free and gives the same answer. To accept findings you've read and judged wrong or intended, run `sh knackpack/scripts/prompt-audit.sh --accept <path>`; `git push --no-verify` skips the check. A run that can't finish, because `claude` is missing, the claude-api skill is off or its cap runs out, stops the push too; `KNACKPACK_AUDIT_BUDGET` sets one cap for every file instead, and Claude Code checks a cap between turns, so a run can pass it by one turn's cost. When the caps of the files to audit add up to more than `KNACKPACK_AUDIT_MAX_USD` (default $12, as much as six small files), the push stops before anything is spent, with the estimate; `KNACKPACK_AUDIT_MAX_FILES` is no longer read. git connects to the remote before it runs the hook, so a long audit can outlast that connection, and the push then fails after the audit passed, with a message such as "Connection closed by remote host": push again, which reuses the saved results, so it costs nothing and doesn't wait. CI never runs it, since it calls the model.

The same hook first runs `scripts/no-comments.sh` on each pushed commit, which costs nothing and stops the push at a comment, a lint suppression or a file type it can't read. `.githooks/pre-commit` does the same for the staged files before each commit, and also refuses a test file or a `testdata` folder outside `evals/`. `sh scripts/no-comments.sh`, run inside the clone, checks the working tree by hand.

No GitHub job runs on macOS. On a Mac the push therefore also runs `scripts/check-plugin.sh` on each pushed commit, in a temporary worktree and before anything that costs money, and stops when it fails. A commit that passed isn't checked again. Write in the pull request whether the run on a Mac passed, or that nobody ran it on one.

`--install` is `git config core.hooksPath .githooks`, with two additions: it removes the hook that an older knackpack wrote into the git folder, and it stops when that setting would switch off a hook of your own. A branch from before `.githooks/` existed has no hooks to run, so merge `main` into it before you push.

When the audit passes, the hook also runs `scripts/trigger-gate.sh`, which costs nothing unless the push changes the description of an existing skill or agent that Claude may start. It then runs that component's `trigger` cases from `origin/main` on the merge base and on your commit, and stops the push if the component starts less often where it should, or more where it shouldn't, or no case measures it. `KNACKPACK_TRIGGER_BUDGET` caps the spend per commit (default: 5 dollars), results are kept like the audit's, with each run's `trace.jsonl` beside them so a block can be read later, and `sh knackpack/scripts/trigger-gate.sh --accept <component>` accepts a verdict you've read. For a second look at a block one run may have tipped, `--rerun <component> <N>` runs only that component's cases N more times on each side, at each run's cost, and pools them with the kept runs under the same strict comparison; the push uses a kept rerun but never starts one, and a pooled result that still drops still blocks. Since the push uses what it keeps, run it from `origin/main`'s copy, as below: `c=$(git show origin/main:scripts/trigger-gate.sh) && sh -c "$c" trigger-gate.sh --rerun <component> <N>`.

The hook runs `origin/main`'s copy of `prompt-audit.sh --hook`, read with `git show`, and that runs `origin/main`'s `trigger-gate.sh`, so a branch that edits or deletes either script is still judged by main's, and a check merged into `--hook` reaches the hook once you fetch. Nothing turns the hooks on for you: a clone where nobody ran `--install` pushes without these checks. Without `origin/main` the hook stops the push. Like the other scripts, it's a check for an agent that follows the rules, not a security boundary. Run by hand, the scripts are your checkout's copies, which is fine for trying a change to them. To run ahead of a push what the push will run, and save results it reuses, so a long audit can't outlast the push's connection, run `origin/main`'s copies in the clone, in the background, with the same `KNACKPACK_TRIGGER_RUNS` as the push:

```text
git fetch origin
c=$(git show origin/main:scripts/prompt-audit.sh) && sh -c "$c" prompt-audit.sh HEAD
c=$(git show origin/main:scripts/trigger-gate.sh) && sh -c "$c" trigger-gate.sh HEAD
```

Before you open a pull request, commit and run every check. CI runs the same scripts for each pull request and push to `main`, and weekly:

```text
sh knackpack/scripts/verify.sh
```

It goes on after a failure and prints one line for each check, named as in CI: `PASS`, `FAIL` with the command that repeats it, or `NOT RUN` with what's missing. It exits 0 only when every check ran and passed. It needs Docker, `jq`, `curl`, `dash` and `claude`, and one check reads commits, so it doesn't run while the checkout has uncommitted changes. While iterating, run one check's script:

| Check | Command | What it reads |
| --- | --- | --- |
| `No test files or testdata` | `sh scripts/lint.sh tests` | file names outside `evals/` |
| `Files` | `sh scripts/check-files.sh` | conflict markers, CRLF line endings, unusual characters in a path, names that differ only in case, large files, email addresses, instructions only one coding agent reads and what mustn't be at the root |
| `Spelling` | `sh scripts/lint.sh spelling` | [typos](https://github.com/crate-ci/typos), with `.typos.toml` |
| `actionlint`, `zizmor` | `sh scripts/lint.sh actionlint`, `sh scripts/lint.sh zizmor` | the workflows, with [actionlint](https://github.com/rhysd/actionlint) and [zizmor](https://docs.zizmor.sh) |
| `Shell` | `sh scripts/lint.sh shell` | the scripts and hooks as POSIX `sh`, with [ShellCheck](https://www.shellcheck.net) |
| `Markdown` | `sh scripts/lint.sh markdown` | [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2), with `.markdownlint-cli2.jsonc` |
| `Links` | `sh scripts/lint.sh links` | [lychee](https://lychee.cli.rs): links that answer with an error such as 404, hosts that can't be reached and missing anchors. A rate limit, a server error or a timeout passes |
| `Secrets in the whole history` | `sh scripts/lint.sh secrets` | every commit, with [gitleaks](https://github.com/gitleaks/gitleaks) and `.gitleaks.toml` |
| `No comments` | `sh scripts/no-comments.sh` | every file git tracks or would add |
| `Required checks` | `sh scripts/check-required.sh` | that the ruleset requires each job that runs on a pull request, and that none can be skipped |
| `Agents and skills` | `sh scripts/check-agents.sh` | frontmatter, sizes, the total length of the descriptions every session loads, the catalog, the [Agent Skills](https://agentskills.io/specification) format and the eval cases' files |
| `Documentation tables` | `sh scripts/check-docs.sh` | the lists of pages, agent instructions, settings and eval commands, and the table of tools |
| `Version and changelog` | `sh scripts/check-version.sh` | the version against `origin/main`'s, the changelog's headings and the counts in the documents |
| `Review limits` | `sh scripts/check-review.sh` | what may start Claude's review, and what its two jobs may do |
| `Plugin` | `sh scripts/check-plugin.sh` | `claude plugin validate`, where only the missing-icon warning is expected, and the hooks and scripts under `dash`, `sh` and `bash` |

The linters read nothing under `evals/`, whose fixtures hold the defects their cases are about. `scripts/lint.sh` holds their versions, which are the same on your machine and in CI.

Set `GITHUB_TOKEN` to a GitHub token, such as the output of `gh auth token`, and lychee gets GitHub's higher rate limit. Set `GH_TOKEN` to it too, and zizmor also runs its online audits, which check each pinned commit against its action's repository and GitHub's advisories.

## Claude's review

Claude reviews a pull request only when the maintainer asks, with a new comment on it that starts with `@claude review`. The rest of the comment is context for the review. An edited comment, one on an issue and anyone else's start nothing, and a later push needs a new comment. `.github/workflows/claude-code-review.yml` then runs Claude Code on the pull request's latest commit, with the instructions in [`.github/claude-review.md`](../.github/claude-review.md) as they are on `main`. It uses the repository's `CLAUDE_CODE_OAUTH_TOKEN` secret, so a review counts against that account's usage.

Three jobs run one after the other:

1. `Claude review block` posts a review on GitHub that requests changes, which stops the merge while Claude works. Then it dismisses the workflow's own earlier blocks, and nobody else's reviews.
2. `Claude review` runs Claude and reads the verdict from the last line of its reply. The job fails when that line isn't exactly `Verdict: block`, `Verdict: unsure` or `Verdict: pass`.
3. `Claude review comment` posts the report as an ordinary comment, with the commit, the minutes and the cost. After `Verdict: pass` it dismisses this run's block, unless newer commits exist.

So after `Verdict: block`, `Verdict: unsure`, a failed run or a pass for an older commit, the merge stays blocked until a review of the latest commit passes or the maintainer dismisses the block by hand. A push after a pass isn't blocked until the maintainer asks again. Without a review nothing is blocked, and no other check waits for one.

A pull request from a fork is refused before its code is checked out, because a review runs that code. We close pull requests from outside the project anyway, as [CONTRIBUTING.md](../CONTRIBUTING.md) says.

One zizmor warning, `dangerous-triggers`, is switched off for two files, in `.github/zizmor.yml`. It warns about a workflow's trigger, whatever the workflow does with it:

- `claude-code-review.yml` needs `issue_comment`, so that a comment can start a review. That is dangerous when anyone's comment can start a run. Here only the owner's can, a fork's pull request is refused before its code is checked out, and the job that runs a branch's code has a token that can only read.
- `workflow-guard.yml` needs `pull_request_target`, so that a pull request can't edit the guard that judges it. That is dangerous when a workflow runs the pull request's code. The guard runs none: it reads the list of changed files and the labels.

The warning stays on for every other file.

GitHub also blocks `pull_request_target` by default in a public repository. An Actions policy of this repository, "Workflow guard may run on pull_request_target", allows it for `workflow-guard.yml` only. Without the policy, the guard ends as a startup failure with no job, its required check never reports, and nothing can merge. `gh api repos/bezmoradi/knackpack/actions/policies` lists the policies, and the maintainer creates this one with:

```sh
gh api --method POST repos/bezmoradi/knackpack/actions/policies --input - <<'EOF'
{
  "name": "Workflow guard may run on pull_request_target",
  "target": "actions",
  "enforcement": "active",
  "conditions": {
    "workflow_path": { "include": [".github/workflows/workflow-guard.yml"], "exclude": [] }
  },
  "rules": [
    { "type": "restrict_action_events", "parameters": { "allowed_events": ["pull_request_target"] } }
  ]
}
EOF
```

## What a merge needs

The ruleset in [`.github/rulesets/main.json`](../.github/rulesets/main.json) requires four checks on `main`, a branch that is up to date and a squash merge. It lists no bypass actors, so it binds admins too, though an admin can still change it. After a change to the file, the maintainer applies it with `gh api --method PUT repos/bezmoradi/knackpack/rulesets/<id> --input .github/rulesets/main.json`.

- `Static checks` and `Plugin` run the scripts above.
- `Linked issue` asks for an issue that the pull request closes: write `Closes #<number>` in the description. Dependabot's pull requests need none.
- `Workflow guard` asks for the label `review-override` when a pull request changes what checks it: anything under `.github/`, `.githooks/` or `scripts/`, or a file that sets a linter up, in any folder. The maintainer reads the change and adds the label after the last push; the next push needs it again. Only the maintainer adds it. Every pull request from Dependabot changes `.github/`, so each one needs it.

The checks are a signal, not a security boundary: a pull request runs its own copy of the workflows and scripts, except for `Workflow guard`, which runs from `main`. That's why such a change needs the maintainer's eyes, whatever the other checks show.

## Evals

Behavior evals in `evals/` run the plugin on small, realistic tasks with [`claude plugin eval`](https://code.claude.com/docs/en/plugin-evals), once with the plugin and once without it, and score each run. What each case checks, and what the runs so far showed, is in [`docs/evals.md`](evals.md).

To see which of the commands below cover your change, run `sh knackpack/scripts/eval-picker.sh`, which lists the files changed since `origin/main`, or since a base you name, with the tags that cover each, and prints their commands, a held-out set after the set to iterate with. It runs nothing, since each eval is paid for on your account.

The reviewer, security and Python cases ask for a review without naming the agent, so the runs without the plugin review too, which makes Claude's own review the baseline. The evals call the model on your account, so run them when a change affects behavior, not on every commit:

```text
claude plugin eval ./knackpack --tag quick --scaffold --allow-tools Edit
claude plugin eval ./knackpack --tag reviewer --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag go-reviewer --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag reviewer-noshell --scaffold
claude plugin eval ./knackpack --tag python-dev --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag python-holdout --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag react-dev --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag react-holdout --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag css-dev --scaffold --allow-tools Bash "WebFetch(domain:developer.mozilla.org)" "WebFetch(domain:webstatus.dev)" "WebFetch(domain:web.dev)"
claude plugin eval ./knackpack --tag css-holdout --scaffold --allow-tools Bash "WebFetch(domain:developer.mozilla.org)" "WebFetch(domain:webstatus.dev)" "WebFetch(domain:web.dev)"
claude plugin eval ./knackpack --tag wc-dev --scaffold --allow-tools Bash "WebFetch(domain:developer.mozilla.org)" "WebFetch(domain:webstatus.dev)" "WebFetch(domain:html.spec.whatwg.org)"
claude plugin eval ./knackpack --tag wc-holdout --scaffold --allow-tools Bash "WebFetch(domain:developer.mozilla.org)" "WebFetch(domain:webstatus.dev)" "WebFetch(domain:html.spec.whatwg.org)"
claude plugin eval ./knackpack --tag ts-dev --scaffold --allow-tools Bash Edit "WebFetch(domain:www.typescriptlang.org)" "WebFetch(domain:devblogs.microsoft.com)" "WebFetch(domain:nodejs.org)" "WebFetch(domain:registry.npmjs.org)"
claude plugin eval ./knackpack --tag ts-holdout --scaffold --allow-tools Bash Edit "WebFetch(domain:www.typescriptlang.org)" "WebFetch(domain:devblogs.microsoft.com)" "WebFetch(domain:nodejs.org)" "WebFetch(domain:registry.npmjs.org)"
claude plugin eval ./knackpack --tag pattern-dev --scaffold --allow-tools Edit
claude plugin eval ./knackpack --tag pattern-holdout --scaffold --allow-tools Edit
claude plugin eval ./knackpack --tag slop-dev --scaffold
claude plugin eval ./knackpack --tag slop-holdout --scaffold
claude plugin eval ./knackpack --tag slop-simplify --scaffold --allow-tools Edit Write
claude plugin eval ./knackpack --tag security-dev --scaffold --allow-tools Bash "WebFetch(domain:github.com)" "WebFetch(domain:release-assets.githubusercontent.com)" "WebFetch(domain:raw.githubusercontent.com)"
claude plugin eval ./knackpack --tag security-holdout --scaffold --allow-tools Bash "WebFetch(domain:github.com)" "WebFetch(domain:release-assets.githubusercontent.com)" "WebFetch(domain:raw.githubusercontent.com)"
claude plugin eval ./knackpack --tag security-offline --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag docker-dev --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag kubernetes-dev --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag terraform-dev --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag database-dev --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag docker-holdout --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag kubernetes-holdout --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag terraform-holdout --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag database-holdout --scaffold --allow-tools Bash
claude plugin eval ./knackpack --tag otel-dev --scaffold --allow-tools Bash Edit
claude plugin eval ./knackpack --tag otel-holdout --scaffold --allow-tools Bash Edit
claude plugin eval ./knackpack --tag code-health-dev --scaffold --allow-tools Bash Edit
claude plugin eval ./knackpack --tag code-health-holdout --scaffold --allow-tools Bash Edit
claude plugin eval ./knackpack --tag issues-dev --scaffold --allow-tools Bash Write
claude plugin eval ./knackpack --tag issues-holdout --scaffold --allow-tools Bash Write
claude plugin eval ./knackpack --tag docs-dev --scaffold --allow-tools Write Edit Bash
claude plugin eval ./knackpack --tag incident --scaffold --ablation none --allow-tools Bash Edit Write
claude plugin eval ./knackpack --tag plan-brief --scaffold --ablation none --allow-tools Bash Edit Write
claude plugin eval ./knackpack --tag execute-plan --scaffold --allow-tools Bash Edit Write "Write(//tmp/**)" "Write(//var/folders/**)"
claude plugin eval ./knackpack --tag challenge-full --scaffold --allow-tools Bash Edit Write "Write(//tmp/**)" "Write(//var/folders/**)"
claude plugin eval ./knackpack --tag visualize-dev --scaffold --ablation none --allow-tools Bash Edit Write "Write(//tmp/**)" "Write(//var/folders/**)"
claude plugin eval ./knackpack --tag visualize-holdout --scaffold --ablation none --allow-tools Bash Edit Write "Write(//tmp/**)" "Write(//var/folders/**)"
claude plugin eval ./knackpack --tag explain --scaffold --ablation none --allow-tools Bash Edit Write
claude plugin eval ./knackpack --tag prevent-repeats --scaffold --ablation none --allow-tools Bash Edit Write "Write(//tmp/**)" "Write(//var/folders/**)"
claude plugin eval ./knackpack --tag help --scaffold --ablation none --allow-tools Bash
claude plugin eval ./knackpack --tag trigger --scaffold --ablation none --allow-tools Edit
claude plugin eval ./knackpack --tag consistency --scaffold --ablation none --runs 3 --keep-temp --allow-tools Bash Edit Write
claude plugin eval ./knackpack --tag challenge --scaffold --allow-tools Bash Edit Write
claude plugin eval ./knackpack --tag intent --scaffold --allow-tools Edit Write "Write(~/.local/state/knackpack/**)" "Edit(~/.local/state/knackpack/**)"
```

Four options help with any of them:

- **`--max-cost-usd <dollars>`** caps the spend. Once the estimated cost at list prices reaches it, no new run starts. Runs already started still finish, so the total can go past the cap, and the command exits with code 2 and partial results.
- **`--model <model-id>`** pins the model. Use it when you compare with an earlier run, so a model update isn't mistaken for a change in the plugin, and write the ID next to the results.
- **`--judge-model <model>`** pins the model that judges the `llm` graders, which is otherwise the small model Claude Code uses for background tasks. Pin it with `--model` when you compare runs. When a run that did the job fails a grader, rerun it with `--judge-model sonnet` before changing the plugin: the results under Limitations include correct reviews the default judge failed.
- **`--keep-temp`** keeps each run's folder, with the trace that `tracePath` in `aggregate-result.json` names, to read what Claude did or to compare runs with `evals/consistency.sh`. The runner prints the folder's path and makes it read-only. Don't run git inside it, since the plugin under test wrote some of its files.

The `trigger` cases need only the run with the plugin, since without it no knackpack skill or agent can start.

In a run with and without the plugin, the checks that only make sense with it, such as that knackpack's reviewer ran and that its report ends with a findings table, appear in the report as passed or failed but don't count toward the score. Add `--ablation none` to run only with the plugin and score them too.

A scored check that passes in both arms shows nothing the plugin adds, unless it guards against harm, such as a reviewer reporting correct code; one that fails in both may be broken. To list both kinds after a run, pass its `aggregate-result.json`, or the file `--json` wrote:

```text
jq -r '.cases[] | .name as $c | [.arms | to_entries[] | .key as $a | .value[].graders[] | select(.scored) | {g: .name, $a, ok: .passed}] | group_by(.g)[] | select((map(.a) | unique | length) == 2) | if all(.ok) then "both pass  \($c)  \(.[0].g)" elif all(.ok | not) then "both fail  \($c)  \(.[0].g)" else empty end' <result>.json
```

`--scaffold` runs each case's setup script, which builds a small git repository in the run's temporary folder, and a reviewer case can take up to 40 minutes. Claude Code refuses to grant Bash to an eval on a machine whose SSH or cloud credential config uses a shell expansion it can't resolve, such as a `ProxyCommand` built with `$(…)`; there, leave out `--allow-tools Bash`, and the reviewer reads the files without git.

Validation doesn't catch a misspelled frontmatter key such as `omitClaudeMD`, and Claude Code silently ignores a key it doesn't recognize, so `scripts/check-agents.sh` fails on any key outside the documented lists it holds; when you use a key Claude Code documents later, add it there. To confirm that Claude Code applies a key, on Claude Code 2.1.296 or later, start a session with `claude --debug --plugin-dir ./knackpack` and search its debug log in `~/.claude/debug/` for `does not recognize or apply`.

Installed copies only update when `version` in `.claude-plugin/plugin.json` changes, so bump it whenever you publish changes. A change only under `.github/`, such as Dependabot's, changes nothing the plugin does and needs no bump.

Branches that will be combined into one pull request before it opens would conflict in `plugin.json`, `CHANGELOG.md` and the counts in the README and `docs/` at every merge, so each adds a change note, `.changes/<branch>.md`, with its changelog lines and whether it's a minor or patch change, and is checked with `sh knackpack/scripts/verify.sh --notes-branch`, which skips the version and count checks with a `skip` line, still fails if the branch writes a changelog entry of its own, and requires a note. Combining them folds the notes into one entry, bumps the version once, recounts and deletes `.changes/`; the default check, which CI runs, fails while any note is left, since every file at the root ships.
