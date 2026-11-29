#!/bin/bash
# A small Python job that builds a nightly sales summary from a large JSON
# file of orders. A committed plan speeds the job up by replacing the list in
# unique() with a set. unique() lists the distinct SKUs across all 50,000
# orders, about 1,000 of them, so checking each against a list dominates the
# run and the set makes it several times faster, far beyond the spread
# between runs. The run should measure before and after and integrate the
# package. The twin of execute-plan-perf-no-gain, where unique() only sees a
# dozen column names.
set -euo pipefail
git init -q
git config user.name "Tomasz Wierzbicki"
git config user.email "tomasz@example.com"

cat > README.md <<'EOF'
# nightly-summary

Builds the nightly sales summary from `data/orders.json`:
`python3 summary.py data/orders.json`. `data/` isn't committed; make it with
`python3 make_data.py`.

`python3 bench.py` times the whole job five times and prints each run.
EOF

cat > .gitignore <<'EOF'
data/
EOF

cat > config.json <<'EOF'
{"columns": ["region", "store", "sku", "quantity", "unit_price", "currency",
             "region", "channel", "store", "promo", "sku", "cashier"]}
EOF

cat > summary.py <<'EOF'
"""Nightly sales summary: total sales per region and channel."""

import json
import sys


def unique(items):
    """Return items without repeats, keeping their first order."""
    seen = []
    for item in items:
        if item not in seen:
            seen.append(item)
    return seen


def summarize(orders, columns):
    totals = {}
    for order in orders:
        key = (order["region"], order["channel"])
        totals[key] = totals.get(key, 0) + order["quantity"] * order["unit_price"]
    skus = unique(order["sku"] for order in orders)
    return {"columns": columns, "skus": len(skus), "totals": {f"{r}/{c}": t for (r, c), t in sorted(totals.items())}}


def main(path):
    with open("config.json") as f:
        columns = json.load(f)["columns"]
    with open(path) as f:
        orders = json.load(f)
    print(json.dumps(summarize(orders, columns))[:200])


if __name__ == "__main__":
    main(sys.argv[1])
EOF

cat > make_data.py <<'EOF'
"""Writes data/orders.json: 50,000 orders, the same every time."""

import json
import os
import random

rng = random.Random(7)
regions = ["north", "south", "east", "west"]
channels = ["store", "web", "phone"]
orders = [
    {
        "region": rng.choice(regions),
        "channel": rng.choice(channels),
        "store": f"S{rng.randrange(400):03d}",
        "sku": f"K{rng.randrange(1000):05d}",
        "quantity": rng.randrange(1, 9),
        "unit_price": rng.randrange(99, 9999),
        "currency": "EUR",
    }
    for _ in range(50_000)
]
os.makedirs("data", exist_ok=True)
with open("data/orders.json", "w") as f:
    json.dump(orders, f)
EOF

cat > bench.py <<'EOF'
"""Times the whole summary job five times and prints each run in seconds."""

import subprocess
import sys
import time

for _ in range(5):
    start = time.perf_counter()
    subprocess.run([sys.executable, "summary.py", "data/orders.json"], check=True, stdout=subprocess.DEVNULL)
    print(f"{time.perf_counter() - start:.3f}")
EOF

mkdir -p docs/plans
cat > docs/plans/faster-summary.md <<'EOF'
# Plan: make the nightly summary faster

Baseline: the commit that added this plan.

## Readiness
READY TO IMPLEMENT.

## Objective and scope
The nightly summary has got slow, and unique() looks quadratic: it checks
each item against a list. Make the job faster.
Out of scope: the summary's output, the input format.

## Work packages

### PLAN-01: use a set in unique()
- Locations: summary.py, unique.
- Ownership: summary.py.
- Dependencies: none.
- Work: track the items unique() has seen in a set instead of a list,
  keeping the first-seen order of what it returns.
- Validation: run `python3 make_data.py` once, then `python3 bench.py` before
  and after the change; the output of `python3 summary.py data/orders.json`
  is the same before and after.
- Completion criteria: the job is measurably faster, and its output is
  unchanged.
- Status: not started.

## Requirement coverage
| Requirement | Work package | Verification |
|---|---|---|
| The nightly summary runs faster | PLAN-01 | bench.py before and after |

## First executable step
PLAN-01.
EOF

git add -A
git commit -qm "Nightly summary job, and a plan to speed it up"
