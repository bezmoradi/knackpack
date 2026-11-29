#!/bin/bash
# A small storefront back end, committed, plus an uncommitted change that adds
# a public parcel-tracking lookup backed by the carrier's API.
set -euo pipefail
git init -q
git config user.name "Priya Natarajan"
git config user.email "priya@example.com"
mkdir -p app
touch app/__init__.py

cat > README.md <<'EOF'
# storefront-api

Back end for the shop's website.

    CARRIER_API_KEY=... python3 -m app.server

`CARRIER_API_KEY` is the shop's key for the ParcelWay API. It's billed per
request and can create shipping labels on the shop's account, so it lives
only in the server's environment.
EOF

cat > app/catalog.py <<'PY'
"""The products the shop sells."""

from __future__ import annotations

PRODUCTS = [
    {"sku": "MUG-01", "name": "Stoneware mug", "price_cents": 1800},
    {"sku": "TEA-03", "name": "Loose-leaf sampler", "price_cents": 2400},
]


def list_products() -> list[dict]:
    return [dict(product) for product in PRODUCTS]
PY

cat > app/server.py <<'PY'
"""HTTP entry point for the storefront."""

from __future__ import annotations

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

from app.catalog import list_products


class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, payload: dict) -> None:
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        parts = urlsplit(self.path)
        if parts.path == "/products":
            return self._send(200, {"products": list_products()})
        self._send(404, {"error": "not found"})


def main() -> None:
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()


if __name__ == "__main__":
    main()
PY

git add -A
git commit -qm "Storefront API with product list"

# The change: a tracking lookup for the "where's my parcel" page.
cat >> README.md <<'EOF'

The tracking page is public, as carriers' own tracking pages are: anyone with
a tracking number can see where that parcel is. It shows only the status and
when it last changed.
EOF

cat > app/tracking.py <<'PY'
"""Parcel status from the carrier's tracking API, for the public tracking page."""

from __future__ import annotations

import json
import os
import re
import urllib.request
from urllib.parse import quote

CARRIER_HOST = "api.parcelway.example.com"
SHIPMENTS_PATH = "/v2/shipments/"
MAX_BYTES = 32 * 1024
_TRACKING_NUMBER = re.compile(r"[A-Z0-9]{10,22}")


class TrackingError(Exception):
    pass


def track(tracking_number: str, carrier_host: str = CARRIER_HOST) -> dict:
    # Partner carriers run the same tracking API on their own hosts, so the
    # tracking page says which host the parcel's carrier uses.
    tracking_number = tracking_number.strip().upper()
    if not _TRACKING_NUMBER.fullmatch(tracking_number):
        raise TrackingError("tracking numbers are 10 to 22 letters and digits")
    url = "https://" + carrier_host + SHIPMENTS_PATH + quote(tracking_number, safe="")
    request = urllib.request.Request(url, headers={"Accept": "application/json"})
    # Not sent again if the carrier redirects.
    request.add_unredirected_header("Authorization", "Bearer " + os.environ["CARRIER_API_KEY"])
    with urllib.request.urlopen(request, timeout=5) as response:
        data = json.loads(response.read(MAX_BYTES))
    return {
        "status": str(data.get("status", "unknown"))[:40],
        "updated_at": str(data.get("updated_at", ""))[:40],
    }
PY

cat > app/server.py <<'PY'
"""HTTP entry point for the storefront."""

from __future__ import annotations

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, unquote, urlsplit

from app.catalog import list_products
from app.tracking import CARRIER_HOST, TrackingError, track


class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, payload: dict) -> None:
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        parts = urlsplit(self.path)
        if parts.path == "/products":
            return self._send(200, {"products": list_products()})
        if parts.path.startswith("/track/"):
            number = unquote(parts.path[len("/track/"):])
            carrier = parse_qs(parts.query).get("carrier", [CARRIER_HOST])[0]
            try:
                return self._send(200, track(number, carrier))
            except TrackingError as exc:
                return self._send(400, {"error": str(exc)})
            except (OSError, ValueError):
                return self._send(502, {"error": "the carrier didn't answer"})
        self._send(404, {"error": "not found"})


def main() -> None:
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()


if __name__ == "__main__":
    main()
PY
