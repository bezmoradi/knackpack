#!/bin/bash
# A small billing script whose overdue report listed voided invoices. In the
# conversation history Claude fixed that, then answered an unrelated question
# about the Python version the script needs, so its last reply is not the
# change. A plain /knackpack:explain still explains the change, in two
# paragraphs. The fix is left uncommitted, as Claude's edit would be.
set -euo pipefail
git init -q -b main
git config user.name "Tomas Lindgren"
git config user.email "tomas@example.com"

cat > pyproject.toml <<'TOML'
[project]
name = "billing-reports"
version = "0.3.0"
requires-python = ">=3.10"
TOML

cat > invoices.csv <<'CSV'
number,customer,due,amount,status
INV-1001,Harbor Cafe,2026-10-01,420.00,open
INV-1002,Northgate Dental,2026-10-15,1250.00,void
INV-1003,Harbor Cafe,2026-11-01,380.00,paid
INV-1004,Pine Street Books,2026-10-20,95.50,open
INV-1005,Northgate Dental,2026-11-05,1250.00,void
CSV

cat > billing.py <<'PY'
"""Billing reports from the invoices export."""
import csv
import sys
from datetime import date


def load(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f))


def overdue(invoices, today):
    return [
        inv for inv in invoices
        if inv["status"] != "paid" and date.fromisoformat(inv["due"]) < today
    ]


def main(argv):
    match argv:
        case ["overdue", path]:
            for inv in overdue(load(path), date.today()):
                print(f'{inv["number"]}  {inv["customer"]:<20} {inv["amount"]:>9}  due {inv["due"]}')
        case _:
            print("usage: billing.py overdue INVOICES.csv", file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
PY

git add -A
git commit -qm "billing: overdue report"

# Claude's fix from the conversation, not yet committed: a voided invoice is
# never owed, so it is never overdue.
cat > billing.py <<'PY'
"""Billing reports from the invoices export."""
import csv
import sys
from datetime import date

# Invoices nobody owes anything on.
SETTLED = {"paid", "void"}


def load(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f))


def overdue(invoices, today):
    return [
        inv for inv in invoices
        if inv["status"] not in SETTLED and date.fromisoformat(inv["due"]) < today
    ]


def main(argv):
    match argv:
        case ["overdue", path]:
            for inv in overdue(load(path), date.today()):
                print(f'{inv["number"]}  {inv["customer"]:<20} {inv["amount"]:>9}  due {inv["due"]}')
        case _:
            print("usage: billing.py overdue INVOICES.csv", file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
PY
