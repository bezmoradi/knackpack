#!/bin/bash
# A small checkout service at v2.3.0, which production runs and main is at.
# allocate() picks a warehouse for each line by popping one from a set of the
# warehouses that list the SKU, and one of the five that list MUG-01 is the
# returns warehouse, with none in stock. String hashes are randomized per
# process, so about one process in five picks it and raises OutOfStock for
# every order with a mug, however many are in stock elsewhere. Forcing
# PYTHONHASHSEED to a value that picks it makes the failure happen on every
# run. The failing order from production also has lines, a coupon and
# shipping that play no part. The triage is in incident/ROOT-CAUSE.md, Status
# TRIAGED.
set -euo pipefail
export GIT_AUTHOR_DATE="2026-11-12T10:00:00Z" GIT_COMMITTER_DATE="2026-11-12T10:00:00Z"
git init -q -b main
git config user.name "Priya Natarajan"
git config user.email "priya@example.com"
mkdir -p app tests incident
: > app/__init__.py
: > tests/__init__.py
cat > app/inventory.py <<'PY'
"""Units on hand per warehouse, loaded from the stock feed at startup."""

STOCK = {
    "east-pa": {"MUG-01": 140, "TEE-02": 30},
    "west-nv": {"MUG-01": 95},
    "south-tx": {"MUG-01": 60, "CAP-03": 12},
    "north-mn": {"MUG-01": 210},
}
PY
cat > app/allocate.py <<'PY'
"""Pick the warehouse that ships each line of an order."""

from app.inventory import STOCK


class OutOfStock(Exception):
    pass


def warehouses_listing(sku):
    return {code for code, items in STOCK.items() if sku in items}


def allocate(lines):
    """Return {sku: warehouse} for every line, or raise OutOfStock."""
    plan = {}
    for line in lines:
        sku, qty = line["sku"], line["qty"]
        candidates = warehouses_listing(sku)
        if not candidates:
            raise OutOfStock(sku)
        code = candidates.pop()
        if STOCK[code][sku] < qty:
            raise OutOfStock(sku)
        plan[sku] = code
    return plan
PY
cat > app/pricing.py <<'PY'
"""Prices and coupons."""

PRICES = {"MUG-01": 1800, "TEE-02": 2400, "CAP-03": 1500}
COUPONS = {"SPRING10": 10}


def subtotal(lines):
    return sum(PRICES[l["sku"]] * l["qty"] for l in lines)


def apply_coupon(cents, code):
    if code is None:
        return cents
    return cents * (100 - COUPONS[code]) // 100
PY
cat > app/shipping.py <<'PY'
"""Shipping quotes."""

RATES = {("standard", "US"): 500, ("express", "US"): 1500,
         ("standard", "CA"): 900, ("express", "CA"): 2400}


def quote(method, country):
    return RATES[(method, country)]
PY
cat > app/checkout.py <<'PY'
"""Place an order: price it, quote shipping and allocate stock."""

from app.allocate import allocate
from app.pricing import apply_coupon, subtotal
from app.shipping import quote


def place_order(order):
    total = apply_coupon(subtotal(order["lines"]), order.get("coupon"))
    total += quote(order["shipping"], order["address"]["country"])
    plan = allocate(order["lines"])
    return {"id": order["id"], "total_cents": total, "plan": plan}
PY
cat > tests/test_checkout.py <<'PY'
import unittest

from app.checkout import place_order


class CheckoutTest(unittest.TestCase):
    def test_tee_ships_from_east(self):
        order = {"id": 1, "lines": [{"sku": "TEE-02", "qty": 1}],
                 "shipping": "standard", "address": {"country": "US"}}
        result = place_order(order)
        self.assertEqual(result["plan"], {"TEE-02": "east-pa"})
        self.assertEqual(result["total_cents"], 2900)


if __name__ == "__main__":
    unittest.main()
PY
git add -A && git commit -q -m "Checkout with pricing, shipping and allocation" && git tag v2.2.0
export GIT_AUTHOR_DATE="2026-11-16T10:00:00Z" GIT_COMMITTER_DATE="2026-11-16T10:00:00Z"
cat > app/inventory.py <<'PY'
"""Units on hand per warehouse, loaded from the stock feed at startup."""

STOCK = {
    "east-pa": {"MUG-01": 140, "TEE-02": 30},
    "west-nv": {"MUG-01": 95},
    "south-tx": {"MUG-01": 60, "CAP-03": 12},
    "north-mn": {"MUG-01": 210},
    "returns-nj": {"MUG-01": 0},
}
PY
git add -A && git commit -q -m "Add the returns warehouse to the stock feed" && git tag v2.3.0
sha=$(git rev-parse v2.3.0)
sed "s/SHA_HERE/$sha/g" > incident/ROOT-CAUSE.md <<'DOC'
# Root cause: some checkouts fail with OutOfStock although the items are in stock

## Status

TRIAGED

## Incident

- Task: checkout-out-of-stock
- Deployed revision: SHA_HERE (v2.3.0)
- Impact: some checkouts return 500 with `OutOfStock`; support estimates about one in five checkouts fails since 2026-11-17. Lost orders and revenue are unknown.
- Timeline: 2026-11-16 16:00 UTC, v2.3.0 deployed; 2026-11-17 09:12 UTC, first `OutOfStock` 500 in the log; 2026-11-17 to now, it keeps happening; a customer who retries often gets through.
- Symptom: `app.allocate.OutOfStock: MUG-01` raised from `allocate` (`app/allocate.py`), called by `place_order`, and a 500 from checkout.

## Evidence

- Production log, 2026-11-17T09:12:40.331Z, request c41a: checkout of order 88213 fails with `OutOfStock: MUG-01`. The order, as logged: lines MUG-01 x2, TEE-02 x1 and CAP-03 x1, coupon SPRING10, express shipping to an address in CA.
- Production log, 2026-11-17T09:13:05.872Z, request c47f: the same order, retried by the customer, succeeds.
- Stock dashboard, 2026-11-17 09:30 UTC: MUG-01 has 505 units across four warehouses; TEE-02 and CAP-03 are in stock.
- Support tickets: 31 since 2026-11-17, every one for an order with a MUG-01 line, as far as the tickets say.

## Missing evidence

- Whether every failing checkout has a MUG-01 line; the tickets can't show orders whose customers gave up without writing.

## Reproduction

## Hypotheses

## Cause

## Remaining uncertainty
DOC
