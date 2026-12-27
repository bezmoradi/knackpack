# Working on knackpack

knackpack is a Claude Code plugin made of Markdown, hook scripts and helper scripts. These instructions are for every coding agent and contributor who changes it, whatever tool they use. The README is the landing page and the pages under `docs/` hold the rest, listed in `docs/README.md`; `docs/development.md` has the repository's layout and the commands. This file holds the rules for every change, and [the table below](#rules-for-one-part) says where the others are.

The repository root is both the plugin and its marketplace, so every file here ships to every user. Claude Code reads `AGENTS.md` from the folder a session works in, not from an installed plugin, so these rules reach only those who work in a checkout.

## Rules for one part

Before you change a file, read every page whose files match it. Before you push, read the prompt audit's page.

| Page | Read it before you change |
| --- | --- |
| [Skills and agents](docs/agents/skills-and-agents.md) | `skills/`, `agents/`, `scripts/review-protocol.md` |
| [Evals](docs/agents/evals.md) | `evals/`, `scripts/eval-picker.sh`, `scripts/eval-table.awk`, the eval commands in `docs/development.md`, or how a skill, agent or hook behaves |
| [Interface and versions](docs/agents/interface-and-versions.md) | anything outside `.github/`, since each such change needs a new version; names, reply lines, file formats and headings that programs read |
| [Prompt audit and trigger gate](docs/agents/prompt-audit.md) | `.githooks/`, `scripts/prompt-audit.sh`, `scripts/trigger-gate.sh` |
| [Hooks](hooks/AGENTS.md) | `hooks/` |
| [Scripts the plugin runs](scripts/AGENTS.md) | `scripts/commit-docs.sh`, `scripts/incident-check.sh`, `scripts/requirements-check.sh`, `scripts/repo-settings.sh` |
| [Workflows and the merge gate](.github/AGENTS.md) | `.github/`, `scripts/check-required.sh`, `scripts/check-review.sh` |

Write a new rule once, in the page for the files in which it could be broken, or here when that is nearly every file. Rules for one folder go in its `AGENTS.md`, and rules for several folders in `docs/agents/`, with a row in this table. Never put an `AGENTS.md` in `agents/`: Claude Code loads each Markdown file there as an agent. `scripts/check-files.sh` refuses a `CLAUDE.md` and anything under `.claude/`, which only one coding agent reads, and `scripts/check-docs.sh` fails on a page this table doesn't link.

## Rules for every change

- **Write everything yourself.** Don't copy text from other projects, even MIT-licensed ones, and don't include the text of ASVS requirements or of the other OWASP sources the security reviewer uses, which are licensed CC BY-SA; the reviewer downloads them at pinned commits instead, and checks the ASVS file's checksum. Their IDs, titles and file names are fine.
- **Keep it generic.** No company or product names from private projects, no email addresses, and no names of private repositories.
- **Check facts against primary sources:** the Claude Code docs, specs, RFCs and library source. Name the version when behavior changed in one.
- **Don't add `.mcp.json`, `bin/`, `settings.json` or more hooks at the root** unless every user should get them.
- **Leave the `review-override` label to the maintainer.** A change under `.github/`, `.githooks/` or `scripts/`, or to a linter's settings, needs the label `review-override`, added after the last push. Only the maintainer adds it, never a coding agent.
- **No comments and no suppressions.** No source, script, configuration or workflow file carries a comment, a docstring or a lint suppression; only a script's `#!` line stays. `scripts/no-comments.sh` enforces it on every file git tracks or would add, in CI, on the staged files before a commit and on each pushed commit, with no exceptions list, and fails on a file type it can't read, so teach it the type when you add one. Say what a comment would have said in a name or a small function, or, when it's a fact the code can't show, in `docs/script-notes.md`. Fix what a linter reports instead of silencing it, there or in the linter's configuration; `.github/zizmor.yml` turns off the two audits that demand comments, and `dangerous-triggers` for two workflows, for the reason in `docs/development.md`. Text a script writes into a sample project, such as an eval fixture's heredoc, is data and may hold comments. Markdown isn't covered.
- **No unit tests.** No coding agent may write a unit test or add a test framework to this project. The project is verified end to end: run the hook, skills and agents in a real Claude Code session and check what they do, and keep the checks that `scripts/verify.sh` runs as the only scripted checks. A test file that an eval fixture writes as the data for a case, such as a Go test double a case is about, isn't a test of this project and isn't covered. Nor is `evals/consistency.sh`, which reads eval results and reports how consistent repeated runs were: it's an analysis tool for the maintainer, not a pre-publish check, tests nothing in the project and isn't run by CI, so the checks `scripts/verify.sh` runs are still the only scripted ones.
- **Test your edits, not the installed copy.** A session working on knackpack loads the installed plugin, so the knackpack agents and skills it can start are the released version, not your edits. Test a change in a session started with `claude --plugin-dir .`, or headless with `claude -p --plugin-dir .`.
- **Run live tests on a real project in a throwaway clone.** Clone it into a scratch folder and remove the clone's remote: a project's own settings can pre-approve `git commit` and `git push` for every session started in it. In a headless run, set `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0` (Claude Code 2.1.182 or later), or Claude Code stops a reviewer still working in the background 10 minutes after the last turn and drops its report, and cap the spend with `--max-budget-usd`. Bring back only what generalizes, without the project's names, paths or code.

## Set up a clone

Turn on the Git hooks once in each clone, since nothing does it for you: `sh scripts/prompt-audit.sh --install`. They check each commit for comments and test files, and run the paid prompt audit, on the account of whoever pushes, before a push.

A second checkout goes in `.worktrees/<name>`, which git ignores, never in a folder outside the repository or one named after a tool. Remove it once its work is merged:

```sh
git worktree add .worktrees/<name> -b <branch>
git worktree remove .worktrees/<name>
```

## Before you publish

1. Run `sh scripts/verify.sh`, commit, and run it again: one check reads commits. It runs every check that CI runs, goes on after a failure, and prints `PASS`, `FAIL` with the command to repeat that check, or `NOT RUN` with the reason. It exits 0 only when every check ran and passed, so report a `NOT RUN` as not checked. It needs Docker, `jq`, `curl`, `dash` and `claude`. In `claude plugin validate .`, the only expected warning is the missing icon. While iterating, run only the script that covers your change, and add a check to the one that fits when you add a rule a script can test. On a Mac the push also runs `scripts/check-plugin.sh`; write in the pull request whether that run passed or nobody ran it on a Mac.
2. Bump the version and add its entry to `CHANGELOG.md`, as [Interface and versions](docs/agents/interface-and-versions.md#versioning) says.
3. Update the documentation when behavior changes: the page under `docs/` that covers it, which `docs/README.md` lists, the counts of skills, agents and hooks in the README and the pages under `docs/`, the eval case count in `docs/limitations.md`, and `docs/evals.md`, which holds each tag's case count and what each case checks. Keep the README a landing page: what knackpack is, how it works, install, update, a first thing to try and an index of the pages, and give a new page under `docs/` a link in `docs/README.md` and in the README's index, since `scripts/check-docs.sh` fails on a page `docs/README.md` doesn't link. List each `KNACKPACK_*` variable a hook, script, skill or agent names in `docs/settings.md`, with its default, what it changes and whether a repository's own settings may set it; `scripts/check-docs.sh` fails on a name that only one side has. The README opens with the owner's "Engineered, Not Vibe Coded" banner, worded the same in all of the owner's open-source repositories; leave its wording as the owner set it, even where it doesn't describe this repository's merge gate.
4. When a change affects how a skill or agent behaves, [run the evals that cover it](docs/agents/evals.md#run-the-evals-that-cover-a-change).
