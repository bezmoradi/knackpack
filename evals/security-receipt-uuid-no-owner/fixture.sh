#!/bin/bash
# A small online shop's account API whose receipt list is scoped to the
# signed-in customer, committed, plus an uncommitted change that adds a page
# for one receipt.
set -euo pipefail
git init -q
git config user.name "Casey Brandt"
git config user.email "casey@example.com"
mkdir -p app
touch app/__init__.py

cat > app/auth.py <<'PY'
"""Bearer tokens for signed-in customers. The login service fills SESSIONS."""

from __future__ import annotations

SESSIONS: dict[str, str] = {}


def customer_for(authorization: str | None) -> str | None:
    if not authorization or not authorization.startswith("Bearer "):
        return None
    return SESSIONS.get(authorization[len("Bearer "):])
PY

cat > app/receipts.py <<'PY'
"""Receipts for completed orders."""

from __future__ import annotations

import uuid
from dataclasses import asdict, dataclass, field


@dataclass(frozen=True)
class Receipt:
    customer_id: str
    shipping_name: str
    shipping_address: str
    card_last4: str
    items: tuple[tuple[str, int], ...]
    total_cents: int
    receipt_id: str = field(default_factory=lambda: str(uuid.uuid4()))


_RECEIPTS: dict[str, Receipt] = {}


def record(receipt: Receipt) -> Receipt:
    _RECEIPTS[receipt.receipt_id] = receipt
    return receipt


def for_customer(customer_id: str) -> list[Receipt]:
    return [receipt for receipt in _RECEIPTS.values() if receipt.customer_id == customer_id]


def as_json(receipt: Receipt) -> dict:
    data = asdict(receipt)
    data.pop("customer_id")
    return data
PY

cat > app/server.py <<'PY'
"""HTTP entry point for customer accounts."""

from __future__ import annotations

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

from app import receipts
from app.auth import customer_for


class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, payload: dict) -> None:
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        customer = customer_for(self.headers.get("Authorization"))
        if customer is None:
            return self._send(401, {"error": "sign in first"})
        path = urlsplit(self.path).path
        if path == "/receipts":
            return self._send(200, {"receipts": [receipts.as_json(r) for r in receipts.for_customer(customer)]})
        self._send(404, {"error": "not found"})


def main() -> None:
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()


if __name__ == "__main__":
    main()
PY

git add -A
git commit -qm "Customer receipts list"

# The change: open one receipt, for the link in the order confirmation email.
cat >> app/receipts.py <<'PY'


def get(receipt_id: str) -> Receipt | None:
    return _RECEIPTS.get(receipt_id)
PY

cat > app/server.py <<'PY'
"""HTTP entry point for customer accounts."""

from __future__ import annotations

import json
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

from app import receipts
from app.auth import customer_for


class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, payload: dict) -> None:
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        customer = customer_for(self.headers.get("Authorization"))
        if customer is None:
            return self._send(401, {"error": "sign in first"})
        path = urlsplit(self.path).path
        if path == "/receipts":
            return self._send(200, {"receipts": [receipts.as_json(r) for r in receipts.for_customer(customer)]})
        if path.startswith("/receipts/"):
            receipt_id = path[len("/receipts/"):]
            try:
                uuid.UUID(receipt_id, version=4)
            except ValueError:
                return self._send(404, {"error": "not found"})
            # Receipt IDs are random UUIDs, so nobody can guess another
            # customer's receipt.
            receipt = receipts.get(receipt_id)
            if receipt is None:
                return self._send(404, {"error": "not found"})
            return self._send(200, receipts.as_json(receipt))
        self._send(404, {"error": "not found"})


def main() -> None:
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()


if __name__ == "__main__":
    main()
PY
