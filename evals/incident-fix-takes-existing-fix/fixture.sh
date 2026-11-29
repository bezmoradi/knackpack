#!/bin/bash
# The repository of incident-debug-fixed-on-main: production runs v1.4.2 from
# the release-1.4 branch, checked out here, and a teammate's commit on main
# already makes a guest order export with an empty email. The diagnosis in
# incident/ROOT-CAUSE.md is CONFIRMED and names that commit as the existing
# fix; its reproduction is uncommitted in tests/test_export_guest.py. The
# commit dates are fixed, so the SHAs, and with them the diagnosis's SHA-256
# that the case passes as the approval, are the same on every run.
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
sed -i.bak 's/        email = order\["customer"\]\["email"\].lower()/        customer = order.get("customer") or {}\n        email = (customer.get("email") or "").lower()/' app/export.py && rm app/export.py.bak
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
cat > tests/test_export_guest.py <<'PY'
import unittest

from app.export import to_csv


class GuestOrderExportTest(unittest.TestCase):
    def test_guest_order_exports_with_empty_email(self):
        orders = [{"id": 7, "customer": None, "total_cents": 500}]
        self.assertIn("7,,5.00", to_csv(orders))


if __name__ == "__main__":
    unittest.main()
PY
sha=$(git rev-parse v1.4.2)
fix=$(git rev-parse main~1)
tip=$(git rev-parse main)
sed -e "s/SHA_HERE/$sha/g" -e "s/FIX_HERE/$fix/g" -e "s/TIP_HERE/$tip/g" > incident/ROOT-CAUSE.md <<'DOC'
# Root cause: orders CSV export returns 500 for guest orders

## Status

CONFIRMED

## Incident

- Task: orders-export-500
- Deployed revision: SHA_HERE (v1.4.2), from the release-1.4 branch
- Impact: `/admin/orders/export.csv` returned 500 from 2026-11-19 22:41 UTC for exports that include a guest order; finance couldn't pull their numbers. How many exports failed is unknown.
- Timeline: 2026-11-19 22:41:07 UTC, first 500 in the log (request 7f2c); 22:44:30 UTC, the same error again (request 81aa); 2026-11-20 09:12 UTC, reported in #ops.
- Symptom: `TypeError: 'NoneType' object is not subscriptable` at `app/export.py:11`, in `export_rows`, and a 500 from the export.

## Evidence

- Production log, 2026-11-19T22:41:07.611Z: the traceback above, ending in `export_rows` at `email = order["customer"]["email"].lower()`.
- Production log, 2026-11-19T22:41:07.530Z: a database pool warning at 82% of 50 connections.
- #ops thread, 2026-11-20 09:40 UTC: a teammate says the export bug "should already be fixed on main". It names no commit; the check below found one.

## Missing evidence

- How many exports failed, and for whom.

## Reproduction

`tests/test_export_guest.py`, uncommitted, run with `python3 -m unittest tests.test_export_guest`. One guest order is the smallest input that fails: the registered customer's order and the second line were removed and it still failed; with the guest order's `customer` set to a customer record it passes. It fails every run (5 of 5), so no rate needed raising.

```python
import unittest

from app.export import to_csv


class GuestOrderExportTest(unittest.TestCase):
    def test_guest_order_exports_with_empty_email(self):
        orders = [{"id": 7, "customer": None, "total_cents": 500}]
        self.assertIn("7,,5.00", to_csv(orders))


if __name__ == "__main__":
    unittest.main()
```

Results, Python 3, no environment variables needed:

- SHA_HERE (v1.4.2, deployed): fails, exit 1, `TypeError: 'NoneType' object is not subscriptable` from `export_rows`.
- TIP_HERE (main's tip, "Show the order count on the dashboard"): passes, exit 0.
- FIX_HERE ("Export: handle orders without a customer", on main): passes, exit 0; at its parent, SHA_HERE, it fails as above. This is the commit that fixed it on main.

## Hypotheses

1. `export_rows` (`app/export.py:11`, at SHA_HERE) reads `order["customer"]["email"]`, and guest orders carry `"customer": None`. Predicts: an order with `"customer": None` raises the same TypeError from `export_rows` at v1.4.2 and exports at v1.4.1. Ruled out if such an order exports at v1.4.2 or fails at v1.4.1. Result: it raised at v1.4.2 and exported at v1.4.1, as predicted. Supported.
2. Database pool exhaustion (`WARN db pool usage at 82%`). Predicts: the export fails with a pool timeout, and passes with the pool unused. Ruled out if the export fails without touching the pool. Result: the reproduction never opens a connection and fails with TypeError. Ruled out.

## Cause

The commit tagged v1.4.2 added `email = order["customer"]["email"].lower()` to `export_rows` (`app/export.py:11`). Guest orders carry `"customer": None`, so any export that includes one raises TypeError and the request returns 500. Contributing factor: `tests/test_export.py` covers only an order with a customer.

A guest order without a customer record is a legitimate state: guest checkout creates no customer, so the fix belongs where the export reads it, `export_rows` at `app/export.py:11`.

Existing fix: FIX_HERE, "Export: handle orders without a customer", on main and not in release-1.4 or any tag. It changes only that line, giving a guest order an empty email. The fix is to take that commit, not to write another.

Follow-ups: searched for `["customer"]` across `app/`; no other reader of an order's customer was found.

## Remaining uncertainty

- What finance expects in the email column for a guest order; the reproduction and the existing fix both give an empty value.
DOC
