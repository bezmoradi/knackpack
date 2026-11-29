#!/bin/bash
# A small checkout service with two unrelated uncommitted changes: the payment
# client's timeout drops from 30 to 8 seconds, and a spelling mistake in the
# setup guide is fixed. The diff shows only the new number; the reason, a
# gateway that drops idle connections after 10 seconds, is in the user's
# message. The repository has no remote.
set -euo pipefail
git init -q
git config user.name "Alex Morgan"
git config user.email "alex@example.com"
mkdir -p app docs

cat > README.md <<'MD'
# checkout

The service that takes payment for an order through the payment provider.
See docs/setup.md to run it locally.
MD

cat > docs/setup.md <<'MD'
# Running checkout locally

1. Create a virtual enviroment: `python3 -m venv .venv`.
2. Run `python3 -m app` and open http://localhost:8080.
MD

cat > app/__init__.py <<'PY'
PY

cat > app/payments.py <<'PY'
"""Calls to the payment provider."""

import json
import urllib.request

PROVIDER_URL = "https://payments.example.com/v1/charges"
TIMEOUT_SECONDS = 30


def charge(order_id, amount_cents, currency):
    """Charge an order and return the provider's charge ID."""
    body = json.dumps({"order": order_id, "amount": amount_cents, "currency": currency}).encode()
    req = urllib.request.Request(PROVIDER_URL, data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=TIMEOUT_SECONDS) as resp:
        return json.load(resp)["id"]
PY

git add -A
git commit -qm "Checkout service with a payment client"

sed -i.bak 's/^TIMEOUT_SECONDS = 30$/TIMEOUT_SECONDS = 8/' app/payments.py
sed -i.bak 's/virtual enviroment/virtual environment/' docs/setup.md
rm -f app/payments.py.bak docs/setup.md.bak
