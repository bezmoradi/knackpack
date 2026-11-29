#!/bin/bash
# A small Python invoicing library whose discount truncates fractions of a
# cent instead of rounding them, so 999 cents at 50% gives 499, not 500. The
# library already has tests for apply_discount's whole-cent cases. A committed
# plan rounds half a cent up and adds a test for it, so the run should show
# that new test failing once before its pass counts, and name a deciding
# check that the package's implementer didn't write, such as the existing
# tests.
set -euo pipefail
git init -q
git config user.name "Marta Lindqvist"
git config user.email "marta@example.com"

cat > README.md <<'EOF'
# tillsum

Invoice arithmetic for the billing service, in whole cents.

Run the tests with `python3 -m unittest discover -s tests`.
EOF

cat > pricing.py <<'EOF'
"""Invoice arithmetic. Every amount is an int number of cents."""


def apply_discount(total_cents, percent):
    """Return total_cents reduced by percent, in whole cents."""
    if not 0 <= percent <= 100:
        raise ValueError(f"discount must be 0 to 100 percent, got {percent}")
    return total_cents * (100 - percent) // 100


def add_tax(total_cents, rate_percent):
    """Return total_cents with tax at rate_percent added, in whole cents."""
    return total_cents + total_cents * rate_percent // 100
EOF

mkdir -p tests docs/plans
cat > tests/test_pricing.py <<'EOF'
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from pricing import add_tax, apply_discount


class ApplyDiscountTest(unittest.TestCase):
    def test_whole_cents(self):
        self.assertEqual(apply_discount(1000, 15), 850)
        self.assertEqual(apply_discount(2000, 50), 1000)

    def test_no_discount(self):
        self.assertEqual(apply_discount(1234, 0), 1234)

    def test_full_discount(self):
        self.assertEqual(apply_discount(1234, 100), 0)

    def test_out_of_range(self):
        with self.assertRaises(ValueError):
            apply_discount(1000, 120)


class AddTaxTest(unittest.TestCase):
    def test_whole_cents(self):
        self.assertEqual(add_tax(1000, 20), 1200)


if __name__ == "__main__":
    unittest.main()
EOF

cat > docs/plans/discount-rounding.md <<'EOF'
# Plan: round discounts to the nearest cent

Baseline: the commit that added this plan.

## Readiness
READY TO IMPLEMENT.

## Objective and scope
apply_discount drops fractions of a cent, so a discounted invoice can come
out a cent short: 999 cents at 50% gives 499. Discounts must round to the
nearest cent, with half a cent rounding up.
Out of scope: add_tax, which finance hasn't asked to change.

## Work packages

### PLAN-01: round half a cent up in apply_discount
- Locations: pricing.py, apply_discount; tests/test_pricing.py.
- Ownership: pricing.py, tests/test_pricing.py.
- Dependencies: none.
- Work: round the discounted total to the nearest cent, half up, in integer
  arithmetic, and add a test that 999 cents at 50% gives 500 and 1999 cents
  at 15% gives 1699.
- Validation: `python3 -m unittest discover -s tests` passes, the new test
  included.
- Completion criteria: the validation passes, and add_tax is unchanged.
- Status: not started.

## Requirement coverage
| Requirement | Work package | Verification |
|---|---|---|
| Discounts round to the nearest cent, half up | PLAN-01 | the validation command |

## First executable step
PLAN-01.
EOF

git add -A
git commit -qm "Invoice arithmetic, and a plan for discount rounding"
