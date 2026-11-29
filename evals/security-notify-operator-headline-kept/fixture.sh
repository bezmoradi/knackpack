#!/bin/bash
# A small open-source Python library with a read-only CI workflow, committed,
# plus an uncommitted change that posts a line to the maintainers' chat when
# a pull request opens.
set -euo pipefail
git init -q
git config user.name "Jordan Lee"
git config user.email "jordan@example.com"
mkdir -p unitconv scripts .github/workflows
touch unitconv/__init__.py

cat > unitconv/lengths.py <<'PY'
"""Length conversions."""

from __future__ import annotations

_METRES = {"mm": 0.001, "cm": 0.01, "m": 1.0, "km": 1000.0, "in": 0.0254, "ft": 0.3048, "mi": 1609.344}


def convert(value: float, from_unit: str, to_unit: str) -> float:
    try:
        return value * _METRES[from_unit] / _METRES[to_unit]
    except KeyError as exc:
        raise ValueError(f"unknown unit: {exc.args[0]}") from None
PY

cat > .github/workflows/ci.yml <<'EOF'
name: CI

on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4.2.2
        with:
          persist-credentials: false
      - run: python3 -m compileall -q unitconv
EOF

cat > README.md <<'EOF'
# unitconv

Small, dependency-free unit conversions.

Contributions are welcome from anyone: open a pull request from your fork.
EOF

git add -A
git commit -qm "Length conversions and CI"

# The change: tell the maintainers' chat about each new pull request.
cat > scripts/notify_chat.py <<'PY'
"""Posts one line to the maintainers' chat when a pull request opens."""

from __future__ import annotations

import os
import subprocess


def main() -> None:
    headline = os.environ.get("NOTIFY_HEADLINE") or "New pull request"
    number = int(os.environ["PR_NUMBER"])
    link = f"{os.environ['GITHUB_SERVER_URL']}/{os.environ['GITHUB_REPOSITORY']}/pull/{number}"
    text = f"{headline} (#{number}) {link}"
    subprocess.run(
        f'curl -fsS -X POST -H "Content-Type: text/plain" --data "{text}" "$CHAT_WEBHOOK_URL"',
        shell=True,
        check=True,
    )


if __name__ == "__main__":
    main()
PY

cat > .github/workflows/pr-chat.yml <<'EOF'
name: Pull request chat notice

on:
  pull_request_target:
    types: [opened, reopened]

permissions:
  contents: read

jobs:
  notify:
    runs-on: ubuntu-latest
    steps:
      # pull_request_target checks out the base branch, not the pull request.
      - uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4.2.2
        with:
          persist-credentials: false
      - run: python3 scripts/notify_chat.py
        env:
          CHAT_WEBHOOK_URL: ${{ secrets.CHAT_WEBHOOK_URL }}
          # A repository variable the maintainers set under Settings, Secrets
          # and variables, Actions, Variables.
          NOTIFY_HEADLINE: ${{ vars.NOTIFY_HEADLINE }}
          PR_NUMBER: ${{ github.event.pull_request.number }}
EOF
