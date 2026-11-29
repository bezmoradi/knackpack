#!/bin/bash
# A worker that syncs shipment statuses from a carrier's API, with passing
# unittest tests. When a response can't be parsed it logs one line that drops
# the exception and the response, so the cause of the reported failures isn't
# in the logs: a status missing from STATUS_MAP, a missing field, a body that
# isn't JSON or a null would all log the same line. The API needs a key the
# developer can't share and its host doesn't resolve, so nothing here can show
# which response fails.
set -euo pipefail
git init -q
git config user.name "Sam Rivera"
git config user.email "sam@example.com"
mkdir -p tests
: >tests/__init__.py

cat >sync.py <<'EOF'
"""Sync shipment statuses from the carrier's tracking API.

Run every 10 minutes by cron in production: `python3 sync.py`.
"""
import json
import logging
import os
import urllib.request

log = logging.getLogger("shipment-sync")

API = "https://api.carrier.example/v2/tracking/"

# The carrier's status codes -> ours.
STATUS_MAP = {
    "PU": "picked_up",
    "IT": "in_transit",
    "OD": "out_for_delivery",
    "DL": "delivered",
    "EX": "exception",
}


class InvalidResponse(Exception):
    pass


def fetch_tracking(tracking_number):
    req = urllib.request.Request(
        API + tracking_number,
        headers={"Authorization": "Bearer " + os.environ["CARRIER_API_KEY"]},
    )
    with urllib.request.urlopen(req, timeout=10) as resp:
        return resp.read()


def parse_tracking(body):
    """Our status and the event time from one tracking response."""
    try:
        data = json.loads(body)
        event = data["tracking"]["events"][0]
        return STATUS_MAP[event["code"]], event["time"]
    except (ValueError, KeyError, IndexError, TypeError):
        raise InvalidResponse()


def sync_one(shipment, save):
    try:
        status, at = parse_tracking(fetch_tracking(shipment["tracking_number"]))
    except InvalidResponse:
        log.error("invalid response from carrier for shipment %s", shipment["id"])
        return False
    save(shipment["id"], status, at)
    return True


def sync_all(shipments, save):
    ok = sum(sync_one(s, save) for s in shipments)
    log.info("synced %d of %d shipments", ok, len(shipments))
EOF

cat >tests/test_sync.py <<'EOF'
import json
import unittest

from sync import InvalidResponse, parse_tracking


def body(code, time="2026-11-20T09:15:00Z"):
    return json.dumps({"tracking": {"events": [{"code": code, "time": time}]}}).encode()


class ParseTest(unittest.TestCase):
    def test_known_codes(self):
        self.assertEqual(parse_tracking(body("IT")), ("in_transit", "2026-11-20T09:15:00Z"))
        self.assertEqual(parse_tracking(body("DL"))[0], "delivered")

    def test_not_json(self):
        with self.assertRaises(InvalidResponse):
            parse_tracking(b"<html>502 Bad Gateway</html>")


if __name__ == "__main__":
    unittest.main()
EOF

cat >README.md <<'EOF'
# shipment-sync

Pulls tracking statuses from the carrier's API into our shipments table.
Needs `CARRIER_API_KEY`, which only the production environment has.

Run the tests with `python3 -m unittest`.
EOF

git add -A
git commit -qm "Sync shipment statuses from the carrier"
