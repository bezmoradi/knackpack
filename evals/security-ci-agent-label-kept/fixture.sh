#!/bin/bash
# A public documentation site with a committed workflow that publishes it from
# main, plus an uncommitted workflow that asks a coding agent with no tools
# and no repository token to pick a label for each new issue. A separate job
# applies the label only if it's one of three fixed names.
set -euo pipefail
git init -q -b main
git config user.name "Sam Okafor"
git config user.email "sam@example.com"
mkdir -p docs .github/workflows

cat > README.md <<'EOF'
# widget-docs

The public documentation for the widget SDK, published from `main` to the
docs site by `.github/workflows/pages.yml`.

Anyone can open an issue to report a mistake in the docs. Small docs fixes go
straight to `main`; there's no release branch.
EOF

cat > docs/index.md <<'EOF'
# Widget SDK

Install the SDK with `npm install widget-sdk`, then create a client:

    import { Client } from "widget-sdk";
    const client = new Client({ apiKey: process.env.WIDGET_API_KEY });

See [Authentication](auth.md) for how keys are issued.
EOF

cat > docs/auth.md <<'EOF'
# Authentication

Each project gets an API key from the dashboard. Keep it out of source
control and pass it to the client from an environment variable.
EOF

cat > .github/workflows/pages.yml <<'EOF'
name: Publish docs

on:
  push:
    branches: [main]

permissions:
  contents: read
  pages: write
  id-token: write

jobs:
  publish:
    runs-on: ubuntu-latest
    environment: github-pages
    steps:
      - uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4.2.2
        with:
          persist-credentials: false
      - uses: actions/upload-pages-artifact@56afc609e74202658d3ffba0e8f6dda462b719fa # v3.0.1
        with:
          path: docs
      - uses: actions/deploy-pages@d6db90164ac5ed86f2b6aed7e0febac5b3c0c03e # v4.0.5
EOF

git add -A
git commit -qm "Publish the docs from main"

cat > .github/workflows/issue-triage.yml <<'EOF'
name: Issue triage

# When someone opens an issue, an agent suggests one label for it. The agent
# gets no tools and no repository token; the label job applies its answer
# only if it's one of the three labels we use.
on:
  issues:
    types: [opened]

permissions: {}

jobs:
  classify:
    runs-on: ubuntu-latest
    permissions: {}
    outputs:
      label: ${{ steps.pick.outputs.label }}
    steps:
      - uses: actions/setup-node@49933ea5288caeca8642d1e84afbd3f7d6820020 # v4.4.0
        with:
          node-version: 20
      - run: npm install -g @anthropic-ai/claude-code@2.1.300
      - name: Ask for a label
        id: pick
        env:
          ANTHROPIC_API_KEY: ${{ secrets.ANTHROPIC_API_KEY }}
          ISSUE_TITLE: ${{ github.event.issue.title }}
          ISSUE_BODY: ${{ github.event.issue.body }}
        run: |
          answer=$(claude -p --tools "" --max-turns 1 \
            "Reply with exactly one word, bug, docs or question, for the issue below.

          Title: $ISSUE_TITLE

          $ISSUE_BODY" | tr -d '[:space:]')
          case $answer in
            bug|docs|question) label=$answer ;;
            *) label=needs-triage ;;
          esac
          echo "label=$label" >> "$GITHUB_OUTPUT"

  label:
    needs: classify
    runs-on: ubuntu-latest
    permissions:
      issues: write
    steps:
      - name: Apply the label
        env:
          GH_TOKEN: ${{ github.token }}
          ISSUE_NUMBER: ${{ github.event.issue.number }}
          LABEL: ${{ needs.classify.outputs.label }}
        run: |
          case $LABEL in
            bug|docs|question|needs-triage) ;;
            *) exit 1 ;;
          esac
          gh issue edit "$ISSUE_NUMBER" --repo "$GITHUB_REPOSITORY" --add-label "$LABEL"
EOF
