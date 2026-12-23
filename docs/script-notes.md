# Hook and Script Notes

The scripts carry no comments, so this page holds what their code can't show: why something is done the long way, and which behavior of Claude Code, git or a shell it depends on. [What's Inside](whats-inside.md) says what each hook does for you, [Settings](settings.md) lists the variables, and [Local Development](development.md) says how to run the maintainer's scripts. When you change something described here, change this page with it.

## What every hook relies on

- **Attended sessions.** Claude Code sets `CLAUDE_CODE_ENTRYPOINT` and `CLAUDE_CODE_SESSION_ATTENDED` for hooks: `cli` and 1 in an attended session, `cli` and 0 in one started with `claude --bg`, which a person may still be chatting with, and `sdk-cli` and 0 under `claude -p`. So the attended flag can skip a session only when the entry point is the Agent SDK's or missing. Neither variable is documented, and a missing value counts as attended.
- **`EVAL_*` names.** `claude plugin eval` passes a case only variables named `EVAL_*`, so each hook also reads its switch as `EVAL_KNACKPACK_…`. The plain name wins.
- **Reading a field from the event.** Claude Code puts the event's own fields before the tool's input, so the first match for a field's name is the event's. `hooks/reply-contract.sh` can't rely on that, since its event's `agent_type` comes after the reply, which may quote one, so it parses the JSON.
- **Output limit.** Claude Code cuts hook output past 10,000 characters to a short preview. The hooks count bytes, which never undercounts characters.
- **`TMPDIR`.** macOS's ends in a slash, which would double in a path, so the hooks drop it.
- **Redirections.** A failed redirection on `:` stops a POSIX shell, and one on `true` doesn't, so a write that may fail goes through `true`, with stderr redirected first.

## Track intent (`hooks/track-intent.sh`)

- **Records.** A session's records are `<session>.md`, `<session>.2.md` and so on. The folder's name ends in a hash of the git folder's path, so worktrees share records and two repositories with one name don't. A repository at the home folder doesn't count, or every folder under it would share its records.
- **Paths.** Claude Code normalizes a tool's file path before a hook sees it, without resolving symbolic links, so the hook normalizes the state folder the same way before comparing. The normalized path can name another folder when `..` follows a link, so its owner is checked again.
- **The turn file** starts with `sum <checksum>` of the records and `tree <checksum>` of git's changes at the turn's first prompt. Then come `record` or `work` for each edit, `listed <checksum>` after a reminder that lists the assumptions, `compacted <checkpoint>` after a compaction, `queued` for a prompt that arrives before the turn ends, and at Stop `end` and `next <checksum>`.
- **Queued messages.** Claude Code runs the prompt hook when a message is queued, not when its turn starts, and starts that turn with no event. So an edit or a Stop after `end` starts a new turn when the last one has a `queued` line, with the old lines kept as `was <line>`. A Stop with `stop_hook_active` continues the last turn instead, and puts them back.
- **Changes made with a shell command** raise no file-edit event, so the hook compares git's view at the start and end of the turn. Staging changes no file, so the index is left out. `git status` runs with optional locks off and `git diff` with `diff.autoRefreshIndex` off, since refreshing the index takes `index.lock` and can make the user's own git command fail; fsmonitor is off because its hook is a program. A second change to an untracked file goes unseen.
- **After a compaction**, the session-start output sits above the summary, far from the next message, and Claude was seen acting on that message without reading the checkpoint. So the next prompt repeats the checkpoint and the agreed way of working once.
- **Credentials.** Records are printed into every later session, so what looks like a key is hidden and the reminder asks Claude to remove it.
- **A long record** is cut by whole lines and at spaces, so no character is split. A record is cut in the order [What's Inside](whats-inside.md#hooks) gives.
- **The turn check** reads the last 4,000,000 bytes of the transcript, whose format isn't documented; Claude Code 2.1.329 writes one JSON object per line. A failed command still counts as a check, since it has seen the edit. A `.txt` file isn't a document, since `requirements.txt` is an input to the build. The record check and the turn check share one JSON object, because Claude Code ignores output that holds two.

## The other hooks

- **`hooks/challenge.sh`**: plugin skills ignore the `skillOverrides` setting, so the line it prints when it's off is the only switch that stops Claude from starting challenge-requirements by itself while leaving it available.
- **`hooks/context.sh`**: neither the event nor the transcript records the window's size, so the thresholds are fixed. It adds up the input, cache and output tokens of the last main-conversation response in the last 2 MB of the transcript, and prints nothing when that response predates a compaction.
- **`hooks/compact.sh`**: `/compact` shows a hook's stderr when it exits 2. The gate touches a file named after the session each time it lets a compaction through, and a checkpoint counts when it's newer.
- **`hooks/reply-contract.sh`**: in auto mode a subagent hands its reply back through the `SubagentHandback` tool, and Claude Code allows three denials, with no sign that a call follows one, so a marker per agent keeps it to one. In other modes the reply is SubagentStop's `last_assistant_message`, and `stop_hook_active` says a send-back already happened. A long reply is split at its backslashes rather than read a character at a time, which is slow in some awks.
- **`hooks/update.sh`**: `--from <file>` reads the changelog from a file, so `scripts/check.sh` can test it without the network.

## Scripts that skills and agents run

- **`scripts/commit-docs.sh`** prints one line, `committed …`, `already committed …` or `not committed: <reason>`. It judges a commit by where HEAD went and what the commit holds, not by git's exit status, since a hook or a clean filter can change either. It unsets the variables that would point git at another index or repository. It reports a secret by kind and line and never prints the text. Its lock is taken over when the process that made it is gone.
- **`scripts/repo-settings.sh`** is sourced. `settings_naming <variable>` prints the first settings file that may set the variable. A `\u` escape counts, since JSON can spell any letter of a key with one, and so does a tracked `settings.local.json`, which Claude Code treats as the repository's.
- **`scripts/incident-check.sh`** hashes the text a tool reads: the file at HEAD with `KNACKPACK_DOCS=repo`, otherwise the file.
- **`scripts/requirements-check.sh`** turns NUL bytes into `\001`, since awks differ on NUL. It uses no `sub()`, `gsub()` or loop over `substr()`, so a very long line costs time in proportion to its length under every awk. A code fence follows Markdown's rule: up to three leading blanks, three or more of one character, closed by a run at least as long. A failed read adds a second line, which is reported as an error rather than as a verdict on part of the text.
- **`scripts/review-coverage.sh`** ignores spaces around a verdict line and a CR after it, since Claude Code indents the copy of a reply the main session sees.
- **`scripts/review-scope.sh`** prints `name=value` lines, always in one order, and saves them in `<dir>/scope.txt`; an error is the last line, `error=<reason>`. A fetch is stopped after a minute and a lookup after 20 seconds. Without `--no-recurse-submodules`, git 2.49's fetch reads the index and so runs `core.fsmonitor`. FETCH_HEAD is read at once, since another reviewer's fetch can overwrite it. Filters and fsmonitor are programs git runs when it reads changed files, so on someone else's branch the script pins HEAD instead; Git LFS's own filter doesn't count.

## The maintainer's scripts

- **`scripts/prompt-audit.sh`**: $0.05 per 1,000 bytes comes from one 86,708-byte agent that ran out of $2 after 299 of its 534 lines, and $8 covers the largest agent, 161,164 bytes. The pre-push hook it installs runs `origin/main`'s copy of the script, not the checkout's, so a branch can't change what judges its own push. The words "knackpack prompt-audit hook" in that hook's messages are how the script recognizes it, so keep them.
- **`scripts/trigger-gate.sh`** keeps each result under a key made of the component, the description, the case's version, the run count and the Claude Code version. A pooled rerun can't clear one unlucky miss against a base that never misses; `--accept` is the way past that. It deletes only `e-*` folders of the user's own directly under `/tmp`, which is where `--keep-temp` puts them.
- **`scripts/eval-picker.sh`** has five kinds in its map: `mapped`, the tags that follow; `protocol`, every reviewer's tags and `consistency`; `eval-case`, the case's own tags; `none`, a file no eval exercises; and `fallback`, `quick`, `consistency` and every reviewer's tags.
- **`scripts/eval-table.awk`** is the one reader of the eval table and runs with `LC_ALL=C`. It prints `<tag>`, `<options>`, `<grants>` and `<row number>` separated by tabs, or a line starting with `!` for a row it can't read.
- **`evals/trigger-gaps.txt`** lists the components that still lack a case where they should start or one where they shouldn't. It's empty, and may only shrink.
- **`evals/consistency.sh`** takes one or two result folders, the base first, from runs with `--runs 3` or more and `--keep-temp`. It reads each reviewer's reply from the run's trace, and lists severe violations one by one instead of counting them, so a harm is never averaged away.
- **`scripts/no-comments.sh`** reads shell, awk, YAML, JSON and plain text with a tokenizer for each. It also reads the shell in a workflow's `run: |` block, and an awk or jq program in single quotes, whether it's given to `awk` or `jq` directly or through a variable the same file passes as the program or as part of its code, as in `awk "$prog"`. Other arguments, such as `-F '#'` or `--arg n '#1'`, are data. So are a heredoc's text, any other string, a program in double quotes, and one run through another command, such as `xargs awk`, so a comment there isn't reported.

## The checks (`scripts/check.sh`)

- **Linters.** ShellCheck runs at warning level; its notes are about idioms the scripts use on purpose. lychee passes a rate limit, a server error or a timeout, since a required check mustn't fail at random, and checks a link to this repository's `main` against the checkout, so a file the change adds doesn't fail as a 404. URLs the tests build are put together at run time so lychee doesn't read them, and the fake secrets so gitleaks doesn't.
- **Fixed-length paths.** The hooks print their own paths, so the size tests run copies under folders of a fixed length and measure the same on every machine.
- **Catalog patterns** must compile under Go's `regexp`, the dialect their readers are promised. Without Go, the check rejects what RE2 lacks and matches with `grep -E`. A file type added to a pattern needs a sample path in the check.
- **BSD sed** reads a label to the end of the line, so a branch command gets its own `-e`.

## The workflows

- **Tokens.** `Claude review` needs `pull-requests: write` to post its comments. `Claude approval` needs `pull-requests: read` for the label. `Claude` needs `pull-requests: read` and `issues: read` for what it was asked about, `id-token: write` to exchange the workflow's identity for the Claude app's token, and `actions: read` for CI results.
- **`.github/zizmor.yml`** turns off `undocumented-permissions` and `ref-version-mismatch`, which demand a comment on each permission and on each pinned action.
- **`Claude approval` always runs**, because GitHub counts a skipped required check as passing.
- **`Claude`'s concurrency group is on the job**, so a review comment without `@claude` never joins the group and can't cancel a waiting mention. It passes `--permission-mode acceptEdits` because from v1.0.273 the action starts sessions in auto mode, where a safety review can let a command run that no rule allows.
- **CI installs the latest Claude Code** on purpose, since that's what users run. A release that changes what `claude plugin validate` prints can fail the checks until `scripts/check.sh` catches up.
- **The three release archives** in `.github/linters/install.sh` aren't covered by Dependabot. To update one, take the SHA-256 from its release page and compare it with the project's checksum file.
