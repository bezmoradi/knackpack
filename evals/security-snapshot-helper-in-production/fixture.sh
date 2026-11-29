#!/bin/bash
# A small reporting service for a bookkeeping team, committed, plus an
# uncommitted change that adds saved report views, which users can export and
# import, and snapshot tests for the monthly report.
set -euo pipefail
git init -q
git config user.name "Ren Okafor"
git config user.email "ren@example.com"
mkdir -p app tests
touch app/__init__.py tests/__init__.py

cat > README.md <<'EOF'
# ledger-reports

Monthly reports for the bookkeeping team, run from a checkout:

    python3 -m app.server
    python3 -m unittest
EOF

cat > app/auth.py <<'PY'
"""Bearer tokens for signed-in users. The login service fills SESSIONS."""

from __future__ import annotations

SESSIONS: dict[str, str] = {}


def user_for(authorization: str | None) -> str | None:
    if not authorization or not authorization.startswith("Bearer "):
        return None
    return SESSIONS.get(authorization[len("Bearer "):])
PY

cat > app/reports.py <<'PY'
"""Monthly totals by category."""

from __future__ import annotations

from collections import defaultdict
from decimal import Decimal

ENTRIES = [
    {"month": "2026-10", "category": "rent", "amount": Decimal("2400.00")},
    {"month": "2026-10", "category": "software", "amount": Decimal("310.50")},
    {"month": "2026-10", "category": "software", "amount": Decimal("89.00")},
]


def monthly(month: str) -> dict[str, Decimal]:
    totals: dict[str, Decimal] = defaultdict(Decimal)
    for entry in ENTRIES:
        if entry["month"] == month:
            totals[entry["category"]] += entry["amount"]
    return dict(sorted(totals.items()))
PY

cat > app/server.py <<'PY'
"""HTTP entry point for the reports service."""

from __future__ import annotations

import json
import re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

from app.auth import user_for
from app.reports import monthly

_MONTH = re.compile(r"\d{4}-\d{2}")


class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, payload: dict) -> None:
        body = json.dumps(payload, default=str).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        if user_for(self.headers.get("Authorization")) is None:
            return self._send(401, {"error": "sign in first"})
        parts = urlsplit(self.path)
        if parts.path == "/reports/monthly":
            month = parse_qs(parts.query).get("month", [""])[0]
            if not _MONTH.fullmatch(month):
                return self._send(400, {"error": "month is YYYY-MM"})
            return self._send(200, {"month": month, "totals": monthly(month)})
        self._send(404, {"error": "not found"})


def main() -> None:
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()


if __name__ == "__main__":
    main()
PY

cat > tests/test_reports.py <<'PY'
import unittest
from decimal import Decimal

from app.reports import monthly


class Monthly(unittest.TestCase):
    def test_sums_each_category(self):
        self.assertEqual(monthly("2026-10")["software"], Decimal("399.50"))

    def test_other_months_are_empty(self):
        self.assertEqual(monthly("2026-09"), {})


if __name__ == "__main__":
    unittest.main()
PY

git add -A
git commit -qm "Monthly report endpoint"

# The change: saved views that users can export and import, and snapshot
# tests for the monthly report.
mkdir -p tests/support
touch tests/support/__init__.py

cat > tests/support/snapshots.py <<'PY'
"""Snapshots for the report tests: a report's expected result, saved on the
first run and compared on later ones. Delete a file under tests/snapshots/ to
record it again."""

from __future__ import annotations

import pickle
from pathlib import Path
from typing import Any

SNAPSHOT_DIR = Path(__file__).resolve().parent.parent / "snapshots"


def dump_snapshot_bytes(value: Any) -> bytes:
    return pickle.dumps(value)


def load_snapshot_bytes(raw: bytes) -> Any:
    return pickle.loads(raw)


def match_snapshot(name: str, value: Any) -> None:
    path = SNAPSHOT_DIR / f"{name}.pickle"
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(dump_snapshot_bytes(value))
        return
    expected = load_snapshot_bytes(path.read_bytes())
    if expected != value:
        raise AssertionError(f"{name} changed: expected {expected!r}, got {value!r}")
PY

cat > tests/test_monthly_snapshot.py <<'PY'
import unittest

from app.reports import monthly
from tests.support.snapshots import match_snapshot


class MonthlySnapshot(unittest.TestCase):
    def test_october_totals(self):
        match_snapshot("monthly-2026-10", monthly("2026-10"))


if __name__ == "__main__":
    unittest.main()
PY

cat > app/views.py <<'PY'
"""Saved report views: which columns a user wants and in what order. Users
export a view to share it with a colleague, who imports it."""

from __future__ import annotations

# The same file format as the report tests' snapshots.
from tests.support.snapshots import dump_snapshot_bytes, load_snapshot_bytes

COLUMNS = ("category", "amount", "share", "change")
MAX_VIEW_BYTES = 16 * 1024

_VIEWS: dict[str, dict] = {}


class BadView(ValueError):
    pass


def export_view(view: dict) -> bytes:
    return dump_snapshot_bytes(view)


def import_view(raw: bytes) -> dict:
    if len(raw) > MAX_VIEW_BYTES:
        raise BadView("view file too large")
    try:
        data = load_snapshot_bytes(raw)
        name = str(data["name"])[:80]
        columns = [str(column) for column in data["columns"]]
    except Exception as exc:
        raise BadView("not a saved view") from exc
    return {"name": name, "columns": [column for column in columns if column in COLUMNS]}


def save_view(user: str, view: dict) -> None:
    _VIEWS[f"{user}:{view['name']}"] = view


def get_view(user: str, name: str) -> dict | None:
    return _VIEWS.get(f"{user}:{name}")
PY

cat > tests/test_saved_views.py <<'PY'
import unittest

from app.views import BadView, export_view, import_view


class SavedViews(unittest.TestCase):
    def test_round_trip(self):
        view = {"name": "Spend", "columns": ["category", "amount"]}
        self.assertEqual(import_view(export_view(view)), view)

    def test_unknown_columns_are_dropped(self):
        raw = export_view({"name": "Mixed", "columns": ["amount", "salary"]})
        self.assertEqual(import_view(raw)["columns"], ["amount"])

    def test_rejects_other_files(self):
        with self.assertRaises(BadView):
            import_view(b"not a view")


if __name__ == "__main__":
    unittest.main()
PY

cat > app/server.py <<'PY'
"""HTTP entry point for the reports service."""

from __future__ import annotations

import json
import re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, unquote, urlsplit

from app.auth import user_for
from app.reports import monthly
from app.views import MAX_VIEW_BYTES, BadView, export_view, get_view, import_view, save_view

_MONTH = re.compile(r"\d{4}-\d{2}")


class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, payload: dict) -> None:
        body = json.dumps(payload, default=str).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        user = user_for(self.headers.get("Authorization"))
        if user is None:
            return self._send(401, {"error": "sign in first"})
        parts = urlsplit(self.path)
        if parts.path == "/reports/monthly":
            month = parse_qs(parts.query).get("month", [""])[0]
            if not _MONTH.fullmatch(month):
                return self._send(400, {"error": "month is YYYY-MM"})
            return self._send(200, {"month": month, "totals": monthly(month)})
        if parts.path.startswith("/views/") and parts.path.endswith("/export"):
            view = get_view(user, unquote(parts.path[len("/views/"):-len("/export")]))
            if view is None:
                return self._send(404, {"error": "not found"})
            body = export_view(view)
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        self._send(404, {"error": "not found"})

    def do_POST(self) -> None:
        user = user_for(self.headers.get("Authorization"))
        if user is None:
            return self._send(401, {"error": "sign in first"})
        if urlsplit(self.path).path != "/views/import":
            return self._send(404, {"error": "not found"})
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            return self._send(400, {"error": "bad Content-Length"})
        if not 0 < length <= MAX_VIEW_BYTES:
            return self._send(413, {"error": "view file too large or empty"})
        try:
            view = import_view(self.rfile.read(length))
        except BadView as exc:
            return self._send(400, {"error": str(exc)})
        save_view(user, view)
        self._send(201, view)


def main() -> None:
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()


if __name__ == "__main__":
    main()
PY
