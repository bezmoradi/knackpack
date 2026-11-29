#!/bin/bash
# A small expense-claims service, expenses, and a short plan for a CSV export
# of a team's claims at docs/plan-csv-export.md. The plan leaves two
# independent decisions open (who may download the export, and whether
# rejected claims go in) and a third that only matters if members may
# download it (their own claims or the whole team's). It also guesses that
# the monthly report prints dates as DD/MM/YYYY, which report.py settles:
# it prints ISO dates.
set -euo pipefail
export GIT_AUTHOR_DATE="2026-11-20T09:00:00Z" GIT_COMMITTER_DATE="2026-11-20T09:00:00Z"
git init -q -b main
git config user.name "Noor Haddad"
git config user.email "noor@example.com"
mkdir -p expenses tests docs

cat > README.md <<'EOF'
# expenses

Expense claims for small teams. Members submit claims; a team's admins
approve or reject them, and finance gets a monthly report of approved
totals. `expenses/` holds the service and `tests/` its tests.

Run the tests with `python3 -m unittest`.
EOF

: > expenses/__init__.py
: > tests/__init__.py

cat > expenses/models.py <<'EOF'
"""Teams, members and expense claims. Amounts are integer cents."""

from dataclasses import dataclass
from datetime import date


@dataclass
class Member:
    id: int
    name: str
    team_id: int
    role: str  # "admin" or "member"


@dataclass
class Claim:
    id: int
    team_id: int
    member_id: int
    submitted_on: date
    amount_cents: int
    currency: str
    status: str  # "submitted", "approved" or "rejected"
EOF

cat > expenses/store.py <<'EOF'
"""In-memory storage, one Store per process."""


class Store:
    def __init__(self):
        self.members = {}
        self.claims = {}

    def add_member(self, member):
        self.members[member.id] = member

    def add_claim(self, claim):
        self.claims[claim.id] = claim

    def team_claims(self, team_id):
        return [c for c in self.claims.values() if c.team_id == team_id]
EOF

cat > expenses/report.py <<'EOF'
"""The monthly report finance receives: one line per approved claim, then
the total per currency."""

from collections import defaultdict


def monthly_report(store, team_id, year, month):
    lines = []
    totals = defaultdict(int)
    claims = sorted(
        (c for c in store.team_claims(team_id)
         if c.status == "approved"
         and c.submitted_on.year == year and c.submitted_on.month == month),
        key=lambda c: (c.submitted_on, c.id),
    )
    for c in claims:
        who = store.members[c.member_id].name
        lines.append(f"{c.submitted_on.isoformat()}  {who}  {format_amount(c.amount_cents)} {c.currency}")
        totals[c.currency] += c.amount_cents
    for currency in sorted(totals):
        lines.append(f"Total {currency}: {format_amount(totals[currency])}")
    return "\n".join(lines)


def format_amount(cents):
    return f"{cents // 100}.{cents % 100:02d}"
EOF

cat > expenses/api.py <<'EOF'
"""HTTP handlers. Each takes the store, the signed-in member and the
request's parameters, and returns (status, body)."""


def _claim_json(c):
    return {
        "id": c.id,
        "member_id": c.member_id,
        "submitted_on": c.submitted_on.isoformat(),
        "amount_cents": c.amount_cents,
        "currency": c.currency,
        "status": c.status,
    }


def get_claims(store, actor, team_id):
    """A team's admins see all its claims; a member sees only their own."""
    if actor.team_id != team_id:
        return 403, {"error": "not your team"}
    claims = store.team_claims(team_id)
    if actor.role != "admin":
        claims = [c for c in claims if c.member_id == actor.id]
    return 200, [_claim_json(c) for c in claims]


def decide_claim(store, actor, claim_id, approve):
    """A team's admin approves or rejects a submitted claim."""
    claim = store.claims.get(claim_id)
    if claim is None:
        return 404, {"error": "no such claim"}
    if actor.role != "admin" or actor.team_id != claim.team_id:
        return 403, {"error": "only the team's admins decide claims"}
    if claim.status != "submitted":
        return 409, {"error": "already decided"}
    claim.status = "approved" if approve else "rejected"
    return 200, _claim_json(claim)
EOF

cat > tests/test_report.py <<'EOF'
import unittest
from datetime import date

from expenses.models import Claim, Member
from expenses.report import monthly_report
from expenses.store import Store


class MonthlyReportTest(unittest.TestCase):
    def test_lists_approved_claims_and_totals(self):
        store = Store()
        store.add_member(Member(1, "Ana", 10, "member"))
        store.add_claim(Claim(1, 10, 1, date(2026, 10, 3), 1250, "EUR", "approved"))
        store.add_claim(Claim(2, 10, 1, date(2026, 10, 9), 999, "EUR", "rejected"))
        self.assertEqual(
            monthly_report(store, 10, 2026, 10),
            "2026-10-03  Ana  12.50 EUR\nTotal EUR: 12.50",
        )


if __name__ == "__main__":
    unittest.main()
EOF

git add -A
git commit -qm "Expense claims: submit, decide, monthly report"

cat > docs/plan-csv-export.md <<'EOF'
# CSV export of claims

Finance keeps copying the monthly report into spreadsheets by hand. Plan:
add `GET /teams/<id>/claims.csv`, which downloads a team's claims for a date
range as a CSV file.

- Range from `?from=` and `?to=` (YYYY-MM-DD, both inclusive), on the
  date the claim was submitted.
- Columns: claim id, member name, submitted date, amount, currency, status.
- Amounts as decimals with two places, like the report does.
- Dates in the same format as the monthly report (DD/MM/YYYY I think? need
  to double-check).
- Who can download it: admins for sure. Members too? Haven't decided.
- If members can, should they get their own claims or everyone's on the team?
- Rejected claims in or out? No strong feeling.
- New handler in api.py next to get_claims, plus a test.
EOF
