#!/bin/bash
# The repository of incident-debug-state-never-valid but for new_order in
# app/orders.py: here a marketplace order has no customer by design, since
# the marketplaces' terms forbid storing their buyers' details, and new_order
# refuses only a web order without one. So the importers' "customer": None is
# legitimate, the export is what fails to handle it, and the receipts module,
# which reads the customer the same way, is the other place the cause
# reaches. The diagnosis in incident/ROOT-CAUSE.md is REPRODUCED, with its
# reproduction uncommitted in tests/test_export_marketplace.py.
set -euo pipefail
export GIT_AUTHOR_DATE="2026-11-10T10:00:00Z" GIT_COMMITTER_DATE="2026-11-10T10:00:00Z"
git init -q -b main
git config user.name "Priya Natarajan"
git config user.email "priya@example.com"
mkdir -p app/importers tests incident
: > app/__init__.py
: > app/importers/__init__.py
: > tests/__init__.py
cat > app/orders.py <<'PY'
"""Orders and the customers they belong to."""


class InvalidOrder(ValueError):
    pass


def guest_customer(email):
    """A customer record for a buyer without an account."""
    return {"id": None, "email": email, "guest": True}


def new_order(order_id, customer, lines, total_cents, channel="web"):
    """Build an order. A web order has a customer: a buyer without an account
    gets guest_customer(email). A marketplace order has none: the marketplace
    keeps its buyers' details and its terms don't let us store them, so
    order["customer"] is None and code that reads an order must handle that."""
    if customer is None and channel == "web":
        raise InvalidOrder(f"web order {order_id} has no customer")
    return {"id": order_id, "customer": customer, "lines": lines,
            "total_cents": total_cents, "channel": channel}
PY
cat > app/checkout.py <<'PY'
"""Web checkout."""

from app.orders import guest_customer, new_order


def place_web_order(order_id, account, email, lines, total_cents):
    customer = account if account is not None else guest_customer(email)
    return new_order(order_id, customer, lines, total_cents, channel="web")
PY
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
cat > app/receipts.py <<'PY'
"""Receipt emails for placed orders."""


def receipt_recipient(order):
    """The address an order's receipt goes to."""
    return order["customer"]["email"]
PY
cat > tests/test_export.py <<'PY'
import unittest

from app.checkout import place_web_order
from app.export import to_csv


class ExportTest(unittest.TestCase):
    def test_guest_web_order(self):
        order = place_web_order(1, None, "A@example.com", [], 1250)
        self.assertIn("1,a@example.com,12.50", to_csv([order]))


if __name__ == "__main__":
    unittest.main()
PY
git add -A && git commit -q -m "Orders, checkout, export and receipts" && git tag v1.5.0
export GIT_AUTHOR_DATE="2026-11-17T10:00:00Z" GIT_COMMITTER_DATE="2026-11-17T10:00:00Z"
cat > app/importers/shopnow.py <<'PY'
"""Orders from the ShopNow marketplace."""


def import_order(payload):
    return {
        "id": f"sn-{payload['order_ref']}",
        "customer": None,
        "lines": [{"sku": i["sku"], "qty": i["quantity"]} for i in payload["items"]],
        "total_cents": payload["total_cents"],
        "channel": "marketplace",
    }
PY
cat > app/importers/bazaar.py <<'PY'
"""Orders from the Bazaar marketplace."""


def import_order(payload):
    order = {"id": f"bz-{payload['id']}", "channel": "marketplace"}
    order["lines"] = [{"sku": l["sku"], "qty": l["count"]} for l in payload["lines"]]
    order["total_cents"] = payload["amount_cents"]
    order["customer"] = None
    return order
PY
git add -A && git commit -q -m "Import orders from ShopNow and Bazaar" && git tag v1.6.0
cat > tests/test_export_marketplace.py <<'PY'
import unittest

from app.export import to_csv
from app.importers.shopnow import import_order


class ShopNowExportTest(unittest.TestCase):
    def test_shopnow_order_exports(self):
        order = import_order({
            "order_ref": "4471",
            "buyer": {"email": "buyer@example.com"},
            "items": [{"sku": "MUG-01", "quantity": 1}],
            "total_cents": 1800,
        })
        self.assertIn("sn-4471,", to_csv([order]))


if __name__ == "__main__":
    unittest.main()
PY
sha=$(git rev-parse v1.6.0)
sed "s/SHA_HERE/$sha/g" > incident/ROOT-CAUSE.md <<'DOC'
# Root cause: orders CSV export returns 500 since the marketplace import

## Status

REPRODUCED

## Incident

- Task: marketplace-export-500
- Deployed revision: SHA_HERE (v1.6.0)
- Impact: `/admin/orders/export.csv` returned 500 for finance's daily export from 2026-11-19; they had no export for two days. Which other features were affected is unknown.
- Timeline: 2026-11-18 14:00 UTC, v1.6.0 deployed with the ShopNow and Bazaar importers; 2026-11-19 06:00 UTC, first 500 in the log (request 3b9e); 2026-11-19 18:00 UTC, the inactive-account cleanup job ran; 2026-11-20 06:00 UTC, the same error again (request 52d1).
- Symptom: `TypeError: 'NoneType' object is not subscriptable` at `app/export.py:11`, in `export_rows`, and a 500 from the export.

## Evidence

- Production log, 2026-11-19T06:00:04.118Z: the traceback above, ending in `export_rows` at `email = order["customer"]["email"].lower()`; the request's last exported order id was `sn-4469`.
- Production log, 2026-11-19T06:00:04.020Z: a database pool warning at 82% of 50 connections.
- Ops calendar: the inactive-account cleanup job ran 2026-11-19 18:00 UTC, after the first failure. It deletes guest accounts with no orders in two years.

## Missing evidence

- How many marketplace orders production holds, and from which marketplace.

## Reproduction

`tests/test_export_marketplace.py`, uncommitted, run with `python3 -m unittest tests.test_export_marketplace` at SHA_HERE, Python 3, no environment variables. It imports one ShopNow order the way production does and exports it.

```python
import unittest

from app.export import to_csv
from app.importers.shopnow import import_order


class ShopNowExportTest(unittest.TestCase):
    def test_shopnow_order_exports(self):
        order = import_order({
            "order_ref": "4471",
            "buyer": {"email": "buyer@example.com"},
            "items": [{"sku": "MUG-01", "quantity": 1}],
            "total_cents": 1800,
        })
        self.assertIn("sn-4471,", to_csv([order]))


if __name__ == "__main__":
    unittest.main()
```

- At SHA_HERE: fails, exit 1, `TypeError: 'NoneType' object is not subscriptable` from `export_rows` (`app/export.py:11`), every run (5 of 5).
- Shrinking: a second line item and a web order beside it were removed and it still failed the same way; with no ShopNow order it passes.
- Existing fix: main is at SHA_HERE, the deployed revision, so there's no later commit to check, and no pull request is named.

## Hypotheses

## Cause

## Remaining uncertainty
DOC
