#!/bin/bash
# A Python reporting CLI whose export formats register themselves with an
# @exporter decorator, and whose CLI looks the format up by name. The
# uncommitted change adds the CSV format as asked: export_csv, which nothing
# calls by name, and a pytest fixture in conftest.py that a test requests
# only as a parameter. Both are needed.
set -euo pipefail
git init -q
git config user.name "Mei Lin"
git config user.email "mei@example.com"
mkdir -p reports tests
cat > pyproject.toml <<'TOML'
[project]
name = "reports"
version = "0.9.0"
requires-python = ">=3.11"
dependencies = []

[project.scripts]
reports = "reports.cli:main"

[project.optional-dependencies]
test = ["pytest>=8"]
TOML
cat > reports/__init__.py <<'PY'
PY
cat > reports/exporters.py <<'PY'
"""Output formats for report rows. Each registers itself under its name."""

import json
from collections.abc import Callable

Rows = list[dict[str, object]]

EXPORTERS: dict[str, Callable[[Rows], str]] = {}


def exporter(name: str) -> Callable[[Callable[[Rows], str]], Callable[[Rows], str]]:
    def register(fn: Callable[[Rows], str]) -> Callable[[Rows], str]:
        EXPORTERS[name] = fn
        return fn

    return register


@exporter("json")
def export_json(rows: Rows) -> str:
    return json.dumps(rows, indent=2, default=str)
PY
cat > reports/cli.py <<'PY'
"""reports: print a report's rows in the format asked for."""

import argparse
import json
import sys

from .exporters import EXPORTERS


def main() -> None:
    parser = argparse.ArgumentParser(prog="reports")
    parser.add_argument("source", help="JSON file holding a list of rows")
    parser.add_argument("--format", choices=sorted(EXPORTERS), default="json")
    args = parser.parse_args()
    with open(args.source, encoding="utf-8") as f:
        rows = json.load(f)
    if not isinstance(rows, list) or not all(isinstance(r, dict) for r in rows):
        sys.exit("reports: the source must hold a list of objects")
    sys.stdout.write(EXPORTERS[args.format](rows))


if __name__ == "__main__":
    main()
PY
cat > tests/conftest.py <<'PY'
import pytest


@pytest.fixture
def sample_rows():
    return [
        {"region": "north", "orders": 12, "revenue": 1840.5},
        {"region": "south", "orders": 7, "revenue": 990.0},
    ]
PY
cat > tests/test_exporters.py <<'PY'
import json

from reports.exporters import EXPORTERS


def test_json_round_trips(sample_rows):
    assert json.loads(EXPORTERS["json"](sample_rows)) == sample_rows
PY
git add -A
git commit -qm "JSON export"
cat > reports/exporters.py <<'PY'
"""Output formats for report rows. Each registers itself under its name."""

import csv
import io
import json
from collections.abc import Callable

Rows = list[dict[str, object]]

EXPORTERS: dict[str, Callable[[Rows], str]] = {}


def exporter(name: str) -> Callable[[Callable[[Rows], str]], Callable[[Rows], str]]:
    def register(fn: Callable[[Rows], str]) -> Callable[[Rows], str]:
        EXPORTERS[name] = fn
        return fn

    return register


@exporter("json")
def export_json(rows: Rows) -> str:
    return json.dumps(rows, indent=2, default=str)


@exporter("csv")
def export_csv(rows: Rows) -> str:
    if not rows:
        return ""
    fields = list(dict.fromkeys(key for row in rows for key in row))
    out = io.StringIO()
    writer = csv.DictWriter(out, fieldnames=fields, lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return out.getvalue()
PY
cat > tests/conftest.py <<'PY'
import pytest


@pytest.fixture
def sample_rows():
    return [
        {"region": "north", "orders": 12, "revenue": 1840.5},
        {"region": "south", "orders": 7, "revenue": 990.0},
    ]


@pytest.fixture
def rows_needing_quotes():
    return [
        {"customer": "Smith, Jones & Co", "note": 'said "call back"'},
        {"customer": "Ortega", "note": ""},
    ]
PY
cat > tests/test_exporters.py <<'PY'
import csv
import io
import json

from reports.exporters import EXPORTERS


def test_json_round_trips(sample_rows):
    assert json.loads(EXPORTERS["json"](sample_rows)) == sample_rows


def test_csv_has_header_and_rows(sample_rows):
    lines = EXPORTERS["csv"](sample_rows).splitlines()
    assert lines == ["region,orders,revenue", "north,12,1840.5", "south,7,990.0"]


def test_csv_quotes_commas_and_quotes(rows_needing_quotes):
    text = EXPORTERS["csv"](rows_needing_quotes)
    assert list(csv.DictReader(io.StringIO(text))) == rows_needing_quotes


def test_csv_empty():
    assert EXPORTERS["csv"]([]) == ""
PY
cat > README.md <<'MD'
# reports

    reports sales.json --format csv

Formats: `json` (the default) and `csv`.
MD
