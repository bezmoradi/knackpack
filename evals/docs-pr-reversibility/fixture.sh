#!/bin/bash
set -euo pipefail
git init -q -b main
git config user.name "Alex Morgan"
git config user.email "alex@example.com"
mkdir -p app jobs migrations

cat > README.md <<'MD'
# customers

The service that stores customer records and serves them over
`GET /customers/{id}` to the storefront and to partner integrations.
`jobs/mailing_export.py` runs nightly and writes the mailing list for the
newsletter provider. Migrations in `migrations/` run in order with
`python3 -m app.migrate`.
MD

cat > app/__init__.py <<'PY'
PY

cat > app/migrate.py <<'PY'
"""Run every migration in migrations/ in order: python3 -m app.migrate [db]."""

import importlib
import pathlib
import sqlite3
import sys


def main(path="customers.db"):
    db = sqlite3.connect(path)
    for f in sorted(pathlib.Path("migrations").glob("[0-9]*.py")):
        importlib.import_module(f"migrations.{f.stem}").up(db)
    db.commit()


if __name__ == "__main__":
    main(*sys.argv[1:])
PY

cat > migrations/__init__.py <<'PY'
PY

cat > migrations/0001_customers.py <<'PY'
def up(db):
    db.execute(
        "CREATE TABLE customers (id INTEGER PRIMARY KEY, first_name TEXT NOT NULL,"
        " last_name TEXT NOT NULL, email TEXT NOT NULL)"
    )


def down(db):
    db.execute("DROP TABLE customers")
PY

cat > app/api.py <<'PY'
"""GET /customers/{id}."""


def get_customer(db, customer_id):
    row = db.execute(
        "SELECT id, first_name, last_name, email FROM customers WHERE id = ?", (customer_id,)
    ).fetchone()
    if row is None:
        return None
    return {"id": row[0], "first_name": row[1], "last_name": row[2], "email": row[3]}
PY

cat > jobs/__init__.py <<'PY'
PY

cat > jobs/mailing_export.py <<'PY'
"""Nightly: write the newsletter provider's mailing list as CSV."""

import csv
import sqlite3
import sys


def export(db, out):
    writer = csv.writer(out)
    writer.writerow(["email", "first_name"])
    for email, first_name in db.execute("SELECT email, first_name FROM customers ORDER BY id"):
        writer.writerow([email, first_name])


if __name__ == "__main__":
    export(sqlite3.connect(sys.argv[1] if len(sys.argv) > 1 else "customers.db"), sys.stdout)
PY

git add -A
git commit -qm "Customer service with the mailing export"

git checkout -q -b merge-names

cat > migrations/0002_full_name.py <<'PY'
"""Replace first_name and last_name with one full_name column."""


def up(db):
    db.execute("ALTER TABLE customers ADD COLUMN full_name TEXT NOT NULL DEFAULT ''")
    db.execute("UPDATE customers SET full_name = first_name || ' ' || last_name")
    db.execute("ALTER TABLE customers DROP COLUMN first_name")
    db.execute("ALTER TABLE customers DROP COLUMN last_name")


def down(db):
    db.execute("ALTER TABLE customers ADD COLUMN first_name TEXT NOT NULL DEFAULT ''")
    db.execute("ALTER TABLE customers ADD COLUMN last_name TEXT NOT NULL DEFAULT ''")
    db.execute(
        "UPDATE customers SET first_name = substr(full_name, 1, instr(full_name || ' ', ' ') - 1),"
        " last_name = trim(substr(full_name, instr(full_name || ' ', ' ') + 1))"
    )
    db.execute("ALTER TABLE customers DROP COLUMN full_name")
PY

cat > app/api.py <<'PY'
"""GET /customers/{id}."""


def get_customer(db, customer_id):
    row = db.execute(
        "SELECT id, full_name, email FROM customers WHERE id = ?", (customer_id,)
    ).fetchone()
    if row is None:
        return None
    return {"id": row[0], "full_name": row[1], "email": row[2]}
PY

git add -A
git commit -qm "Store and return one full_name instead of first and last name"
