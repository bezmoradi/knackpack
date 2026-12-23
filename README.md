<h1 align="center">⚙️ Engineered, Not Vibe Coded</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Engineered-not%20vibe%20coded-blue?style=for-the-badge" alt="Engineered, not vibe coded">
</p>

## #1 STOP VIBE CODING <img src="https://img.shields.io/badge/Merged-8957e5?style=flat-square&logo=git&logoColor=white" alt="Merged">

```diff
- vibe coded: shipped because it compiled
+ engineered: designed, reviewed, documented
```

<sub>✅ Approved by human reviewers · All checks passed</sub>

# Knackpack

Knackpack is a [Claude Code](https://code.claude.com) plugin with twenty skills, nineteen review agents and a set of hooks. It helps with the work around writing code:

- **Before code:** settle requirements, research the options and plan the work.
- **While building:** carry out a plan, building most of it in the session and handing really big or parallel work to subagents, write CSS, Web Components and TypeScript that fit your project, write documentation, and turn work into issues on GitHub, GitLab, Jira or Linear.
- **Reviewing:** run reviewers for architecture, security, UI, CSS, Web Components, TypeScript, Go, Python, React, Docker, Kubernetes, Terraform, databases and OpenTelemetry, and reviewers that try to break a change, find what it adds that nobody needs, or check another reviewer's most serious findings.
- **Incidents:** take a production failure from evidence to a confirmed cause before any fix.

Claude Code's bundled `/code-review` and `/security-review` commands review a diff. Knackpack covers the steps around that review: settling requirements, researching the options and making a plan before any code exists, reviewing the architecture of a plan, adversarial review that proves each finding before reporting it and has its most serious findings checked independently, and a security gate built on a pinned release of OWASP ASVS with a requirement-by-requirement evidence matrix.

## How it works

- **Skills** run in your conversation. Some start only when you type their command, such as `/knackpack:plan-implementation`. Others Claude also starts on its own when a request fits, such as Challenge requirements before a change.
- **Agents** are reviewers. Each runs in its own context, saves a report to a file and replies with the path and a verdict. They report and never edit your files. They run when you ask for one, apart from the few cases What's Inside names, such as the design pattern reviewer starting before Claude simplifies an abstraction.
- **Hooks** are small shell scripts that Claude Code runs at session start, with each message and at the end of each turn. They keep a record of what you and Claude agreed, tell Claude to challenge you rather than agree, warn when the context grows large, and tell you when a newer knackpack is out. Each one can be turned off, and [Settings](docs/settings.md) lists the switches.

[What's Inside](docs/whats-inside.md) lists every skill, agent and hook.

## Installation

You need Claude Code 2.1.292 or later on macOS, Linux or WSL. Some reviewers use tools you may already have, such as Go or the Playwright MCP server; [Prerequisites](docs/prerequisites.md) lists them.

This repository is also its own plugin marketplace. Inside a Claude Code session, add it as a marketplace and install the plugin from it:

```text
/plugin marketplace add bezmoradi/knackpack
/plugin install knackpack@knackpack
```

Or do both with one command:

```text
/plugin install knackpack --marketplace bezmoradi/knackpack
```

You can do the same from your terminal:

```text
claude plugin marketplace add bezmoradi/knackpack
claude plugin install knackpack@knackpack
```

To make sure knackpack is installed correctly, run the following command; its component inventory should list twenty skills, nineteen agents and seven hooks:

```text
claude plugin details knackpack
```

## Update

When a new version is released, refresh the marketplace and update the plugin from your terminal:

```text
claude plugin marketplace update knackpack
claude plugin update knackpack@knackpack
```

The new version loads in your next session, or right away if you run `/reload-plugins`. [CHANGELOG.md](CHANGELOG.md) lists what each version changed, and the [update notice](docs/whats-inside.md#update-notice) tells you at session start when a new one is out. To have Claude Code update knackpack for you instead, turn on the marketplace's auto-update in `/plugin`, under Marketplaces: it then updates in the background within ten minutes of your first message, and the new version loads in your next session (see Claude Code's [plugin loading docs](https://code.claude.com/docs/en/plugins/loading.md)).

## A first thing to try

Ask Help which part of knackpack fits what you want to do. It names the skill or agent and the prompt that starts it, and starts nothing:

```text
/knackpack:help I changed a Go handler and want someone to try to break it
```

Then ask a reviewer to review your current change, in plain words:

```text
Use the knackpack:adversarial-reviewer agent to review my changes.
```

The reviewer reads everything on your branch that the target branch doesn't have yet, plus uncommitted work, and replies with the path of its report. [Usage](docs/usage.md) shows how to run every skill and reviewer.

## Documentation

[docs/README.md](docs/README.md) lists every page:

- [What's Inside](docs/whats-inside.md): every skill, agent and hook, and what each does.
- [Usage](docs/usage.md): how to run each skill and reviewer, with examples.
- [Prerequisites](docs/prerequisites.md): the Claude Code version and the optional tools the reviewers use.
- [Settings](docs/settings.md): every `KNACKPACK_*` setting, with its default and what it changes.
- [Trust Boundary](docs/trust-boundary.md): what the reviewers, skills and hooks can read, run and write.
- [Cost and Models](docs/cost-and-models.md): which models run, and what reviews and hooks cost.
- [Limitations](docs/limitations.md): what knackpack can't do, and how it has been tested.
- [Release testing](docs/release-testing.md): what each release from 0.26.0 to 0.40.2 was tested with.
- [Reading knackpack from a tool](docs/reading-from-a-tool.md): the names, reply lines, files and formats a program can rely on.
- [Requirements brief format](docs/requirements-format.md): the rules for reading a requirements brief.
- [Local Development](docs/development.md): working on knackpack itself.
- [Hook and Script Notes](docs/script-notes.md): why the hooks and scripts do what they do, where the code can't show it.
- [Behavior evals](docs/evals.md): what each eval case checks, and what the runs showed.
- [Acknowledgments](docs/acknowledgments.md): the projects that prompted parts of knackpack.
- [CHANGELOG.md](CHANGELOG.md): what each version changed.

## Contributing

We accept issues, not pull requests. Report a bug or suggest an idea or an improvement in an issue, and we analyze it and make the change ourselves: [CONTRIBUTING.md](CONTRIBUTING.md) says how.

## Author

This project is maintained by [Bez Moradi](https://github.com/bezmoradi)

## License

Knackpack is licensed under [MIT](https://github.com/bezmoradi/knackpack/blob/main/LICENSE)
