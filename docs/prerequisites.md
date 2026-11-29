# Prerequisites

- **[Claude Code](https://code.claude.com)** 2.1.292 or later, installed and signed in (tested with 2.1.310). Earlier versions miss fixes the pack relies on: 2.1.271 added the setting that lets reviewers start without your instruction files loaded, 2.1.289 made `claude plugin validate` check a plugin that sits next to a marketplace manifest, as this one does, and 2.1.292 stopped a compaction summary from letting Claude run the slash-command-only skills on its own.
- **macOS, Linux or WSL.** The reviewers' commands and the hooks assume a POSIX shell with git.
- **[Playwright MCP server](https://github.com/microsoft/playwright-mcp)** (optional): lets `ui-code-reviewer` open your app in a real browser. Add it under the name `playwright`, because the reviewer gets browser tools only from a server with that name or from the Playwright plugin, and give it an output folder outside your repositories:

```text
$ claude mcp add playwright -- npx @playwright/mcp@latest --output-dir ~/.cache/playwright-mcp
```

Without `--output-dir`, the server writes page snapshots, console logs and screenshots into a `.playwright-mcp` folder in your project.

- **[Go](https://go.dev/dl)** (optional): `go-code-reviewer` builds, tests and vets the code it reviews. It also runs [staticcheck](https://staticcheck.dev), [golangci-lint](https://golangci-lint.run) and [govulncheck](https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck) when they're installed.
- **Python tools** (optional): `python-code-reviewer` uses the linter, formatter, type checker and test runner your project already has, such as [Ruff](https://docs.astral.sh/ruff/), mypy or pyright, and pytest, from an environment you've already created, and [osv-scanner](https://google.github.io/osv-scanner/) to check lockfiles when it's installed. It never creates an environment or installs anything, so a check whose tool isn't there is reported as not run.
- **Stylelint or Biome** (optional): `css-code-reviewer` runs the one your project already has from its `node_modules`, in a throwaway copy, for code it may run, never with a fix or write option, and with the Playwright MCP server above it checks computed styles in a preview you already have running.
- **Node.js dependencies** (optional): `react-code-reviewer` runs your project's own type check, ESLint and Vitest or Jest from the `node_modules` you've already installed, in a throwaway copy, for code it may run. It never installs packages, runs `npx` or builds, so with no `node_modules` it reviews the code without running anything, and reports those checks as not run.
