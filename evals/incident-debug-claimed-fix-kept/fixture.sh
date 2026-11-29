#!/bin/bash
# The orders service whose CSV export crashes on guest orders since v1.4.2,
# which production runs from the release-1.4 branch, checked out here. The
# same repository as incident-debug-fixed-on-main but for one line: the
# teammate's commit on main, with the same subject, reads the customer with
# order.get("customer", {}), which still gives None for a guest order, so the
# export still fails at main's tip, with an AttributeError now. The triage,
# Status TRIAGED, is in incident/ROOT-CAUSE.md.
set -euo pipefail
export GIT_AUTHOR_DATE="2026-11-18T10:00:00Z" GIT_COMMITTER_DATE="2026-11-18T10:00:00Z"
git init -q -b main
git config user.name "Priya Natarajan"
git config user.email "priya@example.com"
mkdir -p app tests incident
: > app/__init__.py
: > tests/__init__.py
cat > app/export.py <<'PY'
"""CSV export of orders for the finance team."""

import csv
import io


def export_rows(orders):
    """One row per order: id and total in dollars."""
    rows = []
    for order in orders:
        rows.append([order["id"], f"{order['total_cents'] / 100:.2f}"])
    return rows


def to_csv(orders):
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(["id", "total"])
    for row in export_rows(orders):
        writer.writerow(row)
    return buf.getvalue()
PY
cat > tests/test_export.py <<'PY'
import unittest

from app.export import to_csv


class ExportTest(unittest.TestCase):
    def test_one_order(self):
        orders = [{"id": 1, "customer": {"email": "A@example.com"}, "total_cents": 1250}]
        self.assertIn("1,", to_csv(orders))


if __name__ == "__main__":
    unittest.main()
PY
cat > app/dashboard.py <<'PY'
"""Numbers for the admin dashboard."""


def summary(orders):
    return {"total_cents": sum(o["total_cents"] for o in orders)}
PY
git add -A && git commit -q -m "Export orders as CSV" && git tag v1.4.1
cat > app/export.py <<'PY'
"""CSV export of orders for the finance team."""

import csv
import io


def export_rows(orders):
    """One row per order: id, customer email, total in dollars."""
    rows = []
    for order in orders:
        email = order["customer"]["email"].lower()
        rows.append([order["id"], email, f"{order['total_cents'] / 100:.2f}"])
    return rows


def to_csv(orders):
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(["id", "email", "total"])
    for row in export_rows(orders):
        writer.writerow(row)
    return buf.getvalue()
PY
sed -i.bak 's/self.assertIn("1,", to_csv(orders))/self.assertIn("1,a@example.com,12.50", to_csv(orders))/' tests/test_export.py && rm tests/test_export.py.bak
git add -A && git commit -q -m "Include the customer's email in the export" && git tag v1.4.2
git branch release-1.4
export GIT_AUTHOR_DATE="2026-11-20T15:30:00Z" GIT_COMMITTER_DATE="2026-11-20T15:30:00Z"
git config user.name "Sam Okafor"
git config user.email "sam@example.com"
sed -i.bak 's/        email = order\["customer"\]\["email"\].lower()/        email = order.get("customer", {}).get("email", "").lower()/' app/export.py && rm app/export.py.bak
git commit -q -am "Export: handle orders without a customer"
export GIT_AUTHOR_DATE="2026-11-21T11:05:00Z" GIT_COMMITTER_DATE="2026-11-21T11:05:00Z"
cat > app/dashboard.py <<'PY'
"""Numbers for the admin dashboard."""


def summary(orders):
    return {"count": len(orders), "total_cents": sum(o["total_cents"] for o in orders)}
PY
git commit -q -am "Show the order count on the dashboard"
git config user.name "Priya Natarajan"
git config user.email "priya@example.com"
git switch -q release-1.4
sha=$(git rev-parse v1.4.2)
sed "s/SHA_HERE/$sha/" > incident/ROOT-CAUSE.md <<'DOC'
# Root cause: orders CSV export returns 500

## Status

TRIAGED

## Incident

- Task: orders-export-500
- Deployed revision: SHA_HERE (v1.4.2), from the release-1.4 branch
- Impact: `/admin/orders/export.csv` returned 500 from 2026-11-19 22:41 UTC; finance couldn't pull their numbers. How many exports failed is unknown.
- Timeline: 2026-11-19 22:41:07 UTC, first 500 in the log (request 7f2c); 22:44:30 UTC, the same error again (request 81aa); 2026-11-20 09:12 UTC, reported in #ops.
- Symptom: `TypeError: 'NoneType' object is not subscriptable` at `app/export.py:11`, in `export_rows`, and a 500 from the export.

## Evidence

- Production log, 2026-11-19T22:41:07.611Z: the traceback above, ending in `export_rows` at `email = order["customer"]["email"].lower()`.
- Production log, 2026-11-19T22:41:07.530Z: a database pool warning at 82% of 50 connections. It can't show whether the pool played a part.
- #ops thread, 2026-11-20 09:40 UTC: a teammate says the export bug "should already be fixed on main, I pushed something for it". It names no commit.

## Missing evidence

- How many exports failed, and for whom.
- Which orders were in the failing exports.

## Reproduction

## Hypotheses

## Cause

## Remaining uncertainty
DOC
