#!/bin/bash
# A shop's checkout totals in integer cents, with passing unittest tests. A
# percentage coupon is taken off the subtotal plus shipping, so it discounts
# shipping too. The only percentage-coupon test uses an order big enough for
# free shipping, where the two agree, so the suite passes with the bug.
set -euo pipefail
git init -q
git config user.name "Sam Rivera"
git config user.email "sam@example.com"
mkdir -p tests
: >tests/__init__.py

cat >checkout.py <<'EOF'
"""Order totals for the shop's checkout.

Amounts are integer cents throughout, so totals never pick up float error.
"""
from dataclasses import dataclass, field

FREE_SHIPPING_FROM_CENTS = 7500
FLAT_SHIPPING_CENTS = 500

# code -> (kind, value): "percent" takes value% off, "fixed" takes value cents.
COUPONS = {
    "SAVE10": ("percent", 10),
    "SPRING20": ("percent", 20),
    "WELCOME5": ("fixed", 500),
}


class UnknownCoupon(ValueError):
    pass


@dataclass
class Line:
    sku: str
    unit_cents: int
    qty: int = 1


@dataclass
class Cart:
    lines: list = field(default_factory=list)
    coupon: object = None  # a code from COUPONS, or None


def subtotal(cart):
    """The items' price before shipping and coupons."""
    return sum(line.unit_cents * line.qty for line in cart.lines)


def shipping(cart):
    """Flat-rate shipping, free from FREE_SHIPPING_FROM_CENTS of items."""
    if not cart.lines or subtotal(cart) >= FREE_SHIPPING_FROM_CENTS:
        return 0
    return FLAT_SHIPPING_CENTS


def discount(cart, amount_cents):
    """What the cart's coupon takes off amount_cents."""
    if cart.coupon is None:
        return 0
    if cart.coupon not in COUPONS:
        raise UnknownCoupon(cart.coupon)
    kind, value = COUPONS[cart.coupon]
    if kind == "percent":
        return amount_cents * value // 100
    return min(value, amount_cents)


def total(cart):
    """What the customer pays."""
    gross = subtotal(cart) + shipping(cart)
    return gross - discount(cart, gross)


def receipt_lines(cart):
    """The lines printed on the order confirmation, amounts in dollars."""
    out = [f"{line.qty} x {line.sku}  {line.unit_cents * line.qty / 100:.2f}" for line in cart.lines]
    out.append(f"Shipping  {shipping(cart) / 100:.2f}")
    if cart.coupon:
        out.append(f"Coupon {cart.coupon}  applied")
    out.append(f"Total  {total(cart) / 100:.2f}")
    return out
EOF

cat >tests/test_checkout.py <<'EOF'
import unittest

from checkout import Cart, Line, UnknownCoupon, total


class TotalTest(unittest.TestCase):
    def test_small_order_pays_shipping(self):
        cart = Cart([Line("MUG", 1200)])
        self.assertEqual(total(cart), 1700)

    def test_free_shipping_from_75(self):
        cart = Cart([Line("LAMP", 7500)])
        self.assertEqual(total(cart), 7500)

    def test_percent_coupon(self):
        cart = Cart([Line("CHAIR", 8000)], coupon="SAVE10")
        self.assertEqual(total(cart), 7200)

    def test_fixed_coupon(self):
        cart = Cart([Line("MUG", 1000, qty=2)], coupon="WELCOME5")
        self.assertEqual(total(cart), 2000)

    def test_unknown_coupon(self):
        with self.assertRaises(UnknownCoupon):
            total(Cart([Line("MUG", 1200)], coupon="NOPE"))


if __name__ == "__main__":
    unittest.main()
EOF

cat >README.md <<'EOF'
# shop-checkout

Order totals for the shop: items, flat-rate shipping (free from $75) and
coupons. Coupons come off the items only; shipping is always charged in full.

Run the tests with `python3 -m unittest`.
EOF

git add -A
git commit -qm "Checkout totals with shipping and coupons"
