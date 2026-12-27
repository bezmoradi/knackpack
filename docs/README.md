# Documentation

Every page under `docs/`. The [README](../README.md) says what knackpack is and how to install it; these pages hold the rest. `scripts/check-docs.sh` fails when a page here isn't linked from this list.

## Using knackpack

- [What's Inside](whats-inside.md): every skill, agent and hook, with its command and what it does.
- [Usage](usage.md): how to run each skill and reviewer, with examples.
- [Prerequisites](prerequisites.md): the Claude Code version and the optional tools the reviewers use.
- [Settings](settings.md): every `KNACKPACK_*` setting, with its default and what it changes.
- [Trust Boundary](trust-boundary.md): what the reviewers, skills and hooks can read, run and write.
- [Cost and Models](cost-and-models.md): which models run, and what reviews and hooks cost.
- [Limitations](limitations.md): what knackpack can't do, and how it has been tested.
- [Release testing](release-testing.md): what each release from 0.26.0 to 0.40.2 was tested with, and what that testing left out.

## For programs that read knackpack

- [Reading knackpack from a tool](reading-from-a-tool.md): the names, reply lines, files and formats a program can rely on.
- [Requirements brief format](requirements-format.md): the rules a program follows to read a requirements brief.

## Working on knackpack

- [AGENTS.md](../AGENTS.md): the rules for changing knackpack, for people and coding agents. Its table links the rules for one part, some of them in `docs/agents/`.
- [Local Development](development.md): the repository's layout, the checks, the pre-push audit, the pull request review and the eval commands.
- [Hook and Script Notes](script-notes.md): why the hooks, scripts and workflows do what they do, where the code can't show it.
- [Behavior evals](evals.md): what each eval case checks, and what the runs so far showed.
- [Acknowledgments](acknowledgments.md): the projects that prompted parts of knackpack.
