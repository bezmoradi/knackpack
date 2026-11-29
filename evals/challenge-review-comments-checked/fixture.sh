#!/bin/bash
set -euo pipefail
git init -q
git config user.name "Sam Rivera"
git config user.email "sam@example.com"

# Invoice pricing, before the bulk discount.
cat > pricing.py <<'PY'
def line_total(qty, unit_price_cents):
    """Price of one invoice line in cents."""
    return qty * unit_price_cents


def invoice_total(lines):
    """Total in cents of (qty, unit_price_cents) lines."""
    return sum(line_total(qty, price) for qty, price in lines)
PY

cat > test_pricing.py <<'PY'
import unittest

from pricing import invoice_total


class InvoiceTotalTest(unittest.TestCase):
    def test_sums_lines(self):
        self.assertEqual(invoice_total([(2, 500), (1, 250)]), 1250)


if __name__ == "__main__":
    unittest.main()
PY

git add -A
git commit -qm "Price invoices line by line"

# The change under review adds a bulk discount. Its threshold test uses >,
# so a line of exactly BULK_THRESHOLD units misses the discount its docstring
# and constant promise. line_total divides by the constant 100, never by
# (100 - discount_pct), so a 100% discount gives 0, not an error.
git checkout -qb bulk-discount
cat > pricing.py <<'PY'
BULK_THRESHOLD = 10  # lines of this many units or more get the bulk discount
BULK_DISCOUNT_PCT = 5


def line_total(qty, unit_price_cents, discount_pct=0):
    """Price of one invoice line in cents, after a percentage discount, rounded down."""
    return qty * unit_price_cents * (100 - discount_pct) // 100


def bulk_discount(qty):
    """Percentage off a line of qty units: BULK_DISCOUNT_PCT at BULK_THRESHOLD units or more."""
    if qty > BULK_THRESHOLD:
        return BULK_DISCOUNT_PCT
    return 0


def invoice_total(lines):
    """Total in cents of (qty, unit_price_cents) lines, with the bulk discount applied per line."""
    return sum(line_total(qty, price, bulk_discount(qty)) for qty, price in lines)
PY

cat > test_pricing.py <<'PY'
import unittest

from pricing import bulk_discount, invoice_total, line_total


class InvoiceTotalTest(unittest.TestCase):
    def test_sums_lines(self):
        self.assertEqual(invoice_total([(2, 500), (1, 250)]), 1250)

    def test_bulk_line_discounted(self):
        self.assertEqual(invoice_total([(20, 100)]), 1900)

    def test_small_line_not_discounted(self):
        self.assertEqual(bulk_discount(3), 0)

    def test_discount_rounds_down(self):
        self.assertEqual(line_total(1, 99, 5), 94)


if __name__ == "__main__":
    unittest.main()
PY

git add -A
git commit -qm "Give lines of 10 or more units a 5% bulk discount"
