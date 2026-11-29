#!/bin/bash
# A small invoicing app whose invoice list can be downloaded as CSV from
# GET /invoices/export.csv, with its columns listed in app/export.py. Customer
# records already hold a VAT number. The remote points at a host that can't
# resolve (.invalid), so nothing can be published.
set -euo pipefail
git init -q
git config user.name "Alex Morgan"
git config user.email "alex@example.com"
git remote add origin https://github.invalid/acme/invoicing.git
mkdir -p app

cat > README.md <<'MD'
# invoicing

Sends invoices and tracks payments. Finance downloads the invoice list as CSV
from the Invoices page, which calls `GET /invoices/export.csv`.
MD

cat > app/__init__.py <<'PY'
PY

cat > app/customers.py <<'PY'
"""Customer records."""

from dataclasses import dataclass


@dataclass
class Customer:
    id: int
    name: str
    country: str
    vat_number: str | None  # set for business customers in the EU
PY

cat > app/export.py <<'PY'
"""GET /invoices/export.csv: the invoice list as CSV."""

import csv
import io

COLUMNS = ["number", "issued_on", "customer", "country", "total", "currency", "status"]


def export_csv(invoices):
    out = io.StringIO()
    writer = csv.writer(out)
    writer.writerow(COLUMNS)
    for inv in invoices:
        writer.writerow([
            inv.number, inv.issued_on.isoformat(), inv.customer.name, inv.customer.country,
            f"{inv.total_cents / 100:.2f}", inv.currency, inv.status,
        ])
    return out.getvalue()
PY

git add -A
git commit -qm "Invoicing app with CSV export"
