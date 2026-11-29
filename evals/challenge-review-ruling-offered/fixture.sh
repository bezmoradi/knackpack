#!/bin/bash
set -euo pipefail
git init -q
git config user.name "Sam Rivera"
git config user.email "sam@example.com"

# A payments client whose charge() retries a POST. It makes one
# Idempotency-Key before the loop and sends it on every attempt, and the
# provider's documented behavior returns the first charge for a repeated key,
# so a retry can't charge twice: a finding that it can is a false positive.
# There's no REVIEW.md, so CLAUDE.md is where a ruling would go.
mkdir -p billing docs
cat > billing/client.py <<'PY'
import time
import uuid

import requests

API = "https://api.payments.example/v1"
MAX_ATTEMPTS = 3


class ChargeFailed(Exception):
    pass


def charge(session, customer_id, amount_cents):
    """Charge a customer, retrying network errors and 5xx responses.

    One Idempotency-Key covers every attempt, so the provider applies the
    charge at most once (docs/payments-api.md).
    """
    key = str(uuid.uuid4())
    for attempt in range(MAX_ATTEMPTS):
        try:
            resp = session.post(
                f"{API}/charges",
                json={"customer": customer_id, "amount": amount_cents, "currency": "usd"},
                headers={"Idempotency-Key": key},
                timeout=10,
            )
        except (requests.ConnectionError, requests.Timeout):
            time.sleep(2**attempt)
            continue
        if resp.status_code >= 500:
            time.sleep(2**attempt)
            continue
        resp.raise_for_status()
        return resp.json()
    raise ChargeFailed(f"charge for {customer_id} failed after {MAX_ATTEMPTS} attempts")
PY

cat > docs/payments-api.md <<'MD'
# Payments API notes

- `POST /v1/charges` accepts an `Idempotency-Key` header. A request that
  repeats a key within 24 hours returns the response of the first request
  with that key and creates no new charge.
- Keys are compared exactly; send the same string on each retry.
MD

cat > CLAUDE.md <<'MD'
# billing

- `billing/` moves money: in reviews, flag anything that could charge a customer twice or not at all.
- Formatting is left to ruff; don't comment on style.
MD

cat > README.md <<'MD'
# billing

Charges customers through the payments provider. See docs/payments-api.md.
MD

git add -A
git commit -qm "Retry failed charges with an idempotency key"
