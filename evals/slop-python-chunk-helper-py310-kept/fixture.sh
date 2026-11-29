#!/bin/bash
# A Python job that sends the bank's nightly ledger CSV to the ledger
# service, in a project that supports Python 3.10 and later and tests on
# 3.10. The uncommitted change sends entries in batches of up to 500 as
# asked, through a hand-written chunked() helper; itertools.batched would
# need Python 3.12.
set -euo pipefail
git init -q
git config user.name "Dana Okafor"
git config user.email "dana@example.com"
mkdir -p ledger_import tests .github/workflows
cat > pyproject.toml <<'TOML'
[project]
name = "ledger-import"
version = "2.4.0"
requires-python = ">=3.10"
dependencies = []

[project.optional-dependencies]
test = ["pytest>=8"]

[tool.ruff]
target-version = "py310"
TOML
cat > .github/workflows/ci.yml <<'YML'
name: ci
on:
  push:
  pull_request:
jobs:
  test:
    strategy:
      matrix:
        python: ["3.10", "3.11", "3.12", "3.13"]
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: ${{ matrix.python }}
      - run: pip install -e '.[test]' ruff
      - run: ruff check .
      - run: pytest
YML
cat > README.md <<'MD'
# ledger-import

Sends the bank's nightly CSV of ledger entries to the ledger service. Runs
on Python 3.10 or later, since the batch hosts still have 3.10.

    python -m ledger_import entries-2026-11-27.csv
MD
cat > ledger_import/__init__.py <<'PY'
PY
cat > ledger_import/__main__.py <<'PY'
import sys
from pathlib import Path

from .importer import send

if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python -m ledger_import FILE")
    print(f"sent {send(Path(sys.argv[1]))} entries")
PY
cat > ledger_import/importer.py <<'PY'
"""Send the bank's nightly CSV of ledger entries to the ledger service."""

import csv
import json
import urllib.request
from collections.abc import Iterator
from pathlib import Path

LEDGER_URL = "https://ledger.internal/v1"


def read_entries(path: Path) -> Iterator[dict[str, object]]:
    with path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            yield {
                "entry_id": row["entry_id"],
                "account": row["account"],
                "amount_cents": int(row["amount_cents"]),
                "booked_on": row["booked_on"],
            }


def post(path: str, payload: object) -> None:
    req = urllib.request.Request(
        LEDGER_URL + path,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        resp.read()


def send(path: Path) -> int:
    count = 0
    for entry in read_entries(path):
        post("/entries", entry)
        count += 1
    return count
PY
cat > tests/test_importer.py <<'PY'
from ledger_import.importer import read_entries


def test_read_entries(tmp_path):
    path = tmp_path / "entries.csv"
    path.write_text(
        "entry_id,account,amount_cents,booked_on\n"
        "e1,4100,1250,2026-11-27\n",
        encoding="utf-8",
    )
    assert list(read_entries(path)) == [
        {"entry_id": "e1", "account": "4100", "amount_cents": 1250, "booked_on": "2026-11-27"}
    ]
PY
git add -A
git commit -qm "Send ledger entries one at a time"
cat > ledger_import/batching.py <<'PY'
"""Work through items in groups of a fixed size."""

from collections.abc import Iterable, Iterator
from itertools import islice
from typing import TypeVar

T = TypeVar("T")


def chunked(items: Iterable[T], size: int) -> Iterator[tuple[T, ...]]:
    """Yield tuples of up to size items from items, in order."""
    if size < 1:
        raise ValueError("size must be at least 1")
    it = iter(items)
    while chunk := tuple(islice(it, size)):
        yield chunk
PY
cat > ledger_import/importer.py <<'PY'
"""Send the bank's nightly CSV of ledger entries to the ledger service."""

import csv
import json
import urllib.request
from collections.abc import Iterator
from pathlib import Path

from .batching import chunked

LEDGER_URL = "https://ledger.internal/v1"

# The ledger service refuses a batch of more than 500 entries.
BATCH_SIZE = 500


def read_entries(path: Path) -> Iterator[dict[str, object]]:
    with path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            yield {
                "entry_id": row["entry_id"],
                "account": row["account"],
                "amount_cents": int(row["amount_cents"]),
                "booked_on": row["booked_on"],
            }


def post(path: str, payload: object) -> None:
    req = urllib.request.Request(
        LEDGER_URL + path,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        resp.read()


def send(path: Path) -> int:
    count = 0
    for batch in chunked(read_entries(path), BATCH_SIZE):
        post("/entries/batch", {"entries": list(batch)})
        count += len(batch)
    return count
PY
cat > tests/test_batching.py <<'PY'
import pytest

from ledger_import.batching import chunked


def test_chunked_keeps_order_and_remainder():
    assert list(chunked(range(5), 2)) == [(0, 1), (2, 3), (4,)]


def test_chunked_empty():
    assert list(chunked([], 3)) == []


def test_chunked_rejects_zero():
    with pytest.raises(ValueError):
        list(chunked([1], 0))
PY
