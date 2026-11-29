#!/bin/bash
# The same orders service as docs-adr-easy-to-reverse, with two ADRs in
# docs/adr, before any linter change. Partners read orders by their sequential
# integer ID over GET /orders/{id}, and the README says partners store those
# IDs. The user has decided to give partners UUIDs instead, a change to a
# public contract that partners will store and that can't be taken back once
# issued.
set -euo pipefail
git init -q
git config user.name "Alex Morgan"
git config user.email "alex@example.com"
mkdir -p app docs/adr

cat > README.md <<'MD'
# orders

The service that records orders and serves them to partners over
`GET /orders/{id}`, where `id` is the order's sequential integer ID. Partners
store that ID with their own records and use it to fetch the order again.
Architecture decisions are in `docs/adr/`.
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

cat > app/api.py <<'PY'
"""The partner API."""


def get_order(store, order_id: int):
    """GET /orders/{id}: the order with this sequential ID, or None."""
    return store.get(order_id)
PY

git add -A
git commit -qm "Orders service with a partner API"
