#!/bin/bash
# An orders service with two ADRs in docs/adr. Its last commit replaced flake8
# with ruff: .flake8 is gone, pyproject.toml configures ruff with the rules
# flake8 ran, and CI runs `ruff check` instead of `flake8`. Going back is one
# revert of that commit, with no data, API or other module depending on the
# choice.
set -euo pipefail
git init -q
git config user.name "Alex Morgan"
git config user.email "alex@example.com"
mkdir -p app docs/adr .github/workflows

cat > README.md <<'MD'
# orders

The service that records orders and serves them to partners over
`GET /orders/{id}`. Architecture decisions are in `docs/adr/`.
MD

cat > docs/adr/0001-record-architecture-decisions.md <<'MD'
# 1. Record architecture decisions

Status: accepted, 2025-03-04

## Context

Decisions about the orders service were spread over chat threads and lost.

## Decision

We record each significant decision as an ADR in this folder, numbered in
order, using this file's headings.

## Consequences

New contributors can read why the service is built the way it is.
MD

cat > docs/adr/0002-store-orders-in-postgresql.md <<'MD'
# 2. Store orders in PostgreSQL

Status: accepted, 2025-03-18

## Context

Orders need transactions across the order and its lines, and partners read
them back by ID.

## Decision

Orders are stored in PostgreSQL 16, one row per order and one per line.

## Consequences

Moving to another store would mean migrating every order and the partners'
read path, so this is costly to undo.
MD

cat > app/__init__.py <<'PY'
PY

cat > app/orders.py <<'PY'
"""Orders and their lines."""


def total_cents(lines):
    """Sum an order's lines, each a (quantity, unit_cents) pair."""
    return sum(quantity * unit_cents for quantity, unit_cents in lines)
PY

cat > .flake8 <<'CFG'
[flake8]
max-line-length = 100
select = E,F,W
CFG

cat > .github/workflows/ci.yml <<'YML'
name: ci
on: [push, pull_request]
jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: pip install flake8==7.1.1
      - run: flake8 app
YML

git add -A
git commit -qm "Orders service, linted with flake8"

rm .flake8
cat > pyproject.toml <<'TOML'
[tool.ruff]
line-length = 100

[tool.ruff.lint]
# The same rule families flake8 ran.
select = ["E", "F", "W"]
TOML
cat > .github/workflows/ci.yml <<'YML'
name: ci
on: [push, pull_request]
jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: pip install ruff==0.8.4
      - run: ruff check app
YML
git add -A
git commit -qm "Lint with ruff instead of flake8"
