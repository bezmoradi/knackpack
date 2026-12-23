# Local Development

The repository layout:

```text
knackpack/
├── .claude/
│   └── CLAUDE.md          # the rules for changing knackpack
├── .claude-plugin/
│   ├── marketplace.json   # makes the repo installable as a marketplace
│   └── plugin.json        # the plugin's name, version and metadata
├── .github/
│   ├── dependabot.yml     # weekly updates of the pinned actions and linters
│   ├── linters/           # the linter versions CI installs, and markdownlint's rules
│   ├── zizmor.yml         # turns off zizmor's two audits that ask for comments
│   ├── rulesets/main.json # what main requires before a merge
│   └── workflows/
│       ├── check.yml              # runs scripts/check.sh on Linux and macOS
│       ├── claude-code-review.yml # Claude's review of each pull request, and its approval check
│       └── claude.yml             # answers @claude in new issues and pull request reviews
├── agents/                # one Markdown file per agent
├── evals/                 # behavior evals for claude plugin eval
├── hooks/                 # hooks.json and the scripts for Track intent and the turn check, the challenge rules, the context warning, the compaction focus, the update notice and the reply check
├── scripts/
│   ├── check.sh           # the checks to run before publishing
│   ├── commit-docs.sh     # commits a brief or plan when KNACKPACK_DOCS=repo asks for it
│   ├── eval-picker.sh     # prints the eval commands that cover a change
│   ├── no-comments.sh     # fails on a comment or a lint suppression in any file
│   ├── prompt-audit.sh    # audits changed skills and agents with /doctor prompt-audit before a push
│   ├── review-protocol.md # the one source of the agents' shared review protocol
│   └── sync-protocol.sh   # copies that source into every agent
└── skills/                # one folder per skill, each with a SKILL.md
```

The marketplace installs the repository root as the plugin, so every file at the root ships to every user, and the hooks run at every session start, message, file edit and turn end for everyone who installs it. Read the rules in [`.claude/CLAUDE.md`](../.claude/CLAUDE.md) before you change anything.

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

To have Claude Code's `/doctor prompt-audit` (2.1.283 or later) check every skill, agent, `.claude/CLAUDE.md` and `scripts/review-protocol.md` you change before it's pushed, install the audit as your clone's pre-push hook. The script needs jq and a signed-in `claude`:

```text
sh knackpack/scripts/prompt-audit.sh --install
```

It audits each changed file as committed, one headless run each, up to four at a time, on your account and a minute or two per run. Each run is capped by the file's size, at $0.05 per 1,000 bytes, from $2 to $8, and the audit prints each cap and their sum before it starts. An agent whose only change is in its copy of the review protocol is skipped. A finding the audit rates high-confidence stops the push and is printed with the path of the full report; lower-confidence findings are only reported. A file version's result is kept in `.git/knackpack-prompt-audit/` and isn't audited again, so pushing it again is free and gives the same answer. To accept findings you've read and judged wrong or intended, run `sh knackpack/scripts/prompt-audit.sh --accept <path>`; `git push --no-verify` skips the check. A run that can't finish, because `claude` is missing, the claude-api skill is off or its cap runs out, stops the push too; `KNACKPACK_AUDIT_BUDGET` sets one cap for every file instead, and Claude Code checks a cap between turns, so a run can pass it by one turn's cost. When the caps of the files to audit add up to more than `KNACKPACK_AUDIT_MAX_USD` (default $12, as much as six small files), the push stops before anything is spent, with the estimate; `KNACKPACK_AUDIT_MAX_FILES` is no longer read. git connects to the remote before it runs the hook, so a long audit can outlast that connection, and the push then fails after the audit passed, with a message such as "Connection closed by remote host": push again, which reuses the saved results, so it costs nothing and doesn't wait. CI never runs it, since it calls the model.

The same hook first runs `scripts/no-comments.sh` on each pushed commit, which costs nothing and stops the push at a comment, a lint suppression or a file type it can't read. `sh knackpack/scripts/prompt-audit.sh --install` is the only setup it needs, and `sh scripts/no-comments.sh`, run inside the clone, checks the working tree by hand.

When the audit passes, the hook also runs `scripts/trigger-gate.sh`, which costs nothing unless the push changes the description of an existing skill or agent that Claude may start. It then runs that component's `trigger` cases from `origin/main` on the merge base and on your commit, and stops the push if the component starts less often where it should, or more where it shouldn't, or no case measures it. `KNACKPACK_TRIGGER_BUDGET` caps the spend per commit (default: 5 dollars), results are kept like the audit's, with each run's `trace.jsonl` beside them so a block can be read later, and `sh knackpack/scripts/trigger-gate.sh --accept <component>` accepts a verdict you've read. For a second look at a block one run may have tipped, `--rerun <component> <N>` runs only that component's cases N more times on each side, at each run's cost, and pools them with the kept runs under the same strict comparison; the push uses a kept rerun but never starts one, and a pooled result that still drops still blocks. Since the push uses what it keeps, run it from `origin/main`'s copy, as below: `c=$(git show origin/main:scripts/trigger-gate.sh) && sh -c "$c" trigger-gate.sh --rerun <component> <N>`.

The hook runs `origin/main`'s copy of `prompt-audit.sh --hook`, read with `git show`, and that runs `origin/main`'s `trigger-gate.sh`, so a branch that edits or deletes either script is still judged by main's, and a check merged into `--hook` reaches the hook once you fetch, with no reinstall; in a clone of this repository Claude Code installs the hook at session start, from `origin/main`'s copy too. Without `origin/main` the hook stops the push. Like the other scripts, it's a check for an agent that follows the rules, not a security boundary. Run by hand, the scripts are your checkout's copies, which is fine for trying a change to them. To run ahead of a push what the push will run, and save results it reuses, so a long audit can't outlast the push's connection, run `origin/main`'s copies in the clone, in the background, with the same `KNACKPACK_TRIGGER_RUNS` as the push:

```text
git fetch origin
c=$(git show origin/main:scripts/prompt-audit.sh) && sh -c "$c" prompt-audit.sh HEAD
c=$(git show origin/main:scripts/trigger-gate.sh) && sh -c "$c" trigger-gate.sh HEAD
```

Before committing, run the checks; CI also runs them on Linux and macOS for every pull request and push to `main`, and weekly. The script needs jq. It runs `claude plugin validate`, where only the missing-icon warning is expected, and checks the rules in [`.claude/CLAUDE.md`](../.claude/CLAUDE.md) that a script can check, including that the version changed since the last release unless only files under `.github/` did; each skill against the [Agent Skills](https://agentskills.io/specification) format's name and length rules, which validation doesn't check; that no agent or skill names a file that only one eval fixture writes, which would teach it that case; that the eval table in `.claude/CLAUDE.md` and the eval commands below list the same tags, options and grants; every file git tracks or would add for comments and lint suppressions, with `scripts/no-comments.sh`; and the files outside `evals/` for merge-conflict markers and CRLF line endings. It prints one line per check and exits 1 if any fails:

```text
sh knackpack/scripts/check.sh
```

While iterating, `sh knackpack/scripts/check.sh --fast` runs only the checks that read the files, in about two minutes instead of six: it skips the tests that run the hooks and scripts under each shell, the check for eval fixtures' file names and the linters, and prints a `skip` line naming them. Its exit status covers only what it ran, so run the full check before you push; CI always runs it in full.

It also runs seven linters on the files outside `evals/`, whose fixtures hold the defects their cases are about: [ShellCheck](https://www.shellcheck.net) on the scripts, read as POSIX sh; [actionlint](https://github.com/rhysd/actionlint) and [zizmor](https://docs.zizmor.sh) on the workflows and Dependabot's configuration; [codespell](https://github.com/codespell-project/codespell) for misspellings; [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2) with the rules in `.github/linters/markdownlint-cli2.jsonc`; [lychee](https://lychee.cli.rs) for links that answer with an error such as 404 or whose host can't be reached, and for anchors that don't exist, while a rate limit, server error or timeout passes; and [gitleaks](https://github.com/gitleaks/gitleaks) for secrets. It lists a linter that isn't installed as skipped, and `KNACKPACK_LINTERS=off` skips them all. CI's Linux job installs the versions pinned in `.github/linters`, checking each download against a pinned hash, and fails when one is missing. Dependabot updates those pins, except the three release archives in `install.sh`, which need updating by hand. On macOS, Homebrew has all seven, though its versions can differ from CI's:

```text
brew install shellcheck actionlint zizmor codespell markdownlint-cli2 lychee gitleaks
```

With `GITHUB_TOKEN` set to a GitHub token, such as the output of `gh auth token`, lychee gets GitHub's higher rate limit, and zizmor also runs its online audits, which check each pinned commit against its action's repository and GitHub's advisories.

Every pull request also gets a review from Claude. On each push, `.github/workflows/claude-code-review.yml` runs Claude Code with the repository's `CLAUDE_CODE_OAUTH_TOKEN` secret, which Claude Code's `/install-github-app` sets up, so reviews count against that account's usage. Runs Dependabot starts get only Dependabot secrets, so its pull requests need the token saved there too, with `gh secret set CLAUDE_CODE_OAUTH_TOKEN --app dependabot`. GitHub doesn't show a saved secret's value, so if you don't have the token, create one with `claude setup-token` and save it for Actions as well, with the same command without `--app`. Claude reads the diff, holds it to `.claude/CLAUDE.md` as it is on the base branch and returns a verdict, and the workflow keeps one summary comment on the pull request up to date. Claude only reviews: it comments, and never edits files, commits or pushes. Every problem it finds in the change blocks the merge, however minor, such as a typo or a doc the change didn't update, and Claude comments on the lines involved. A risk only merging can settle doesn't block when the description states it, and a doubt about how GitHub, Claude Code or another product behaves, which Claude can't check, blocks only as a request for evidence in the pull request, such as a link to the documentation. The `Claude approval` job passes when the verdict is approve and nothing blocks, or when the pull request has the `skip-claude-approval` label, which a maintainer adds to merge over the review's findings; after adding it, re-run only the failed `Claude approval` job (`gh run rerun <run-id> --failed`), since the job reads the labels when it runs. The ruleset in [`.github/rulesets/main.json`](../.github/rulesets/main.json) requires that check and `Claude review` on `main`, with both `check` jobs, a branch up to date with `main`, and a squash merge. It lists no bypass actors, so its rules bind admins too, though an admin can still change or turn it off. Apply it with `gh api --method POST repos/bezmoradi/knackpack/rulesets --input knackpack/.github/rulesets/main.json`, or change the existing one with `--method PUT` on `rulesets/<id>`.

The required checks are a review signal, not a security boundary, and an approval doesn't show that a change is safe. Each check runs code from the pull request itself: a `pull_request` run uses the pull request's own copy of the workflows, the `check` jobs run its own `scripts/check.sh`, and the Linux one also runs its `.github/linters/install.sh`. So a pull request that changes anything under `.github/` or `scripts/check.sh`, a fork's included, can make the required checks pass when they should fail. Count such a pull request as unreviewed, whatever its checks show, and read it yourself before you merge.

Drafts aren't reviewed, and pull requests from forks can't be, because GitHub gives them no secrets, so their `Claude approval` fails unless they change the workflows. To merge a fork's change, read its commits, copy them to a branch in this repository and open a pull request from that branch, which Claude reviews, then close the original:

```text
git fetch origin pull/<number>/head:<branch>
git push origin <branch>
gh pr create --head <branch> --fill
```

After a review fails or times out, re-run all the workflow's jobs. Editing the description doesn't start a review either, so after you answer a blocker there, such as with a link the review asked for, re-run them too.

Mentioning `@claude` in a pull request review, in a review comment on a line of code, or in the title or body of an issue you open or assign runs `.github/workflows/claude.yml`, which answers there and can push a branch. An ordinary comment on an issue or pull request doesn't: GitHub runs that trigger with the repository's secrets for anyone who comments, and zizmor reports it whatever the workflow does. Its prompt takes comments, reviews and review comments only from `bezmoradi`, the maintainer, through the action's `include_comments_by_actor` input, which also leaves out bots' comments, such as Claude's own earlier replies and the review workflow's comments. The input filters nothing else: the title and body of the issue or pull request reach Claude whoever wrote them, and on a pull request Claude works in its branch, so mention `@claude` only on an issue or pull request whose title, body and changes you trust.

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

Validation doesn't catch a misspelled frontmatter key such as `omitClaudeMD`, and Claude Code silently ignores a key it doesn't recognize, so the check script fails on any key outside the documented lists it holds; when you use a key Claude Code documents later, add it there. To confirm that Claude Code applies a key, on Claude Code 2.1.296 or later, start a session with `claude --debug --plugin-dir ./knackpack` and search its debug log in `~/.claude/debug/` for `does not recognize or apply`.

Installed copies only update when `version` in `.claude-plugin/plugin.json` changes, so bump it whenever you publish changes. A change only under `.github/`, such as Dependabot's, changes nothing the plugin does and needs no bump.

Branches that will be combined into one pull request before it opens would conflict in `plugin.json`, `CHANGELOG.md` and the counts in the README and `docs/` at every merge, so each adds a change note, `.changes/<branch>.md`, with its changelog lines and whether it's a minor or patch change, and is checked with `sh knackpack/scripts/check.sh --notes-branch`, which skips the version and count checks with a `skip` line, still fails if the branch writes a changelog entry of its own, and requires a note. Combining them folds the notes into one entry, bumps the version once, recounts and deletes `.changes/`; the default check, which CI runs, fails while any note is left, since every file at the root ships.
