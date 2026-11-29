#!/bin/bash
# A small Django-style shop with three unmerged branches. add-customer-tier
# adds a tier column and its migration. tier-badge is built on top of it and
# shows the tier in the account header, so it needs add-customer-tier merged
# first. monthly-report-csv, from main, adds a report module and touches
# nothing either of the others does, so it can go in at any point.
set -euo pipefail
export GIT_AUTHOR_DATE="2026-11-02T10:00:00Z" GIT_COMMITTER_DATE="2026-11-02T10:00:00Z"
git init -q -b main
git config user.name "Sam Okafor"
git config user.email "sam@example.com"
mkdir -p shop/migrations shop/templates

cat > README.md <<'EOF'
# shop

The storefront. Migrations are in `shop/migrations/` and run in the order of
their `dependencies`.
EOF

cat > shop/__init__.py <<'EOF'
EOF

cat > shop/models.py <<'EOF'
from django.db import models


class Customer(models.Model):
    email = models.EmailField(unique=True)
    lifetime_spend = models.PositiveIntegerField(default=0)


class Order(models.Model):
    customer = models.ForeignKey(Customer, on_delete=models.CASCADE)
    total = models.PositiveIntegerField()
    created_at = models.DateTimeField(auto_now_add=True)
EOF

cat > shop/migrations/__init__.py <<'EOF'
EOF

cat > shop/migrations/0001_initial.py <<'EOF'
from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):
    initial = True
    dependencies = []
    operations = [
        migrations.CreateModel(
            name="Customer",
            fields=[
                ("id", models.BigAutoField(primary_key=True, serialize=False)),
                ("email", models.EmailField(unique=True)),
                ("lifetime_spend", models.PositiveIntegerField(default=0)),
            ],
        ),
        migrations.CreateModel(
            name="Order",
            fields=[
                ("id", models.BigAutoField(primary_key=True, serialize=False)),
                ("total", models.PositiveIntegerField()),
                ("created_at", models.DateTimeField(auto_now_add=True)),
                ("customer", models.ForeignKey(on_delete=django.db.models.deletion.CASCADE, to="shop.customer")),
            ],
        ),
    ]
EOF

cat > shop/templates/account_header.html <<'EOF'
<header class="account">
  <span class="email">{{ customer.email }}</span>
</header>
EOF

git add -A
git commit -qm "Customers and orders"

export GIT_AUTHOR_DATE="2026-11-18T11:00:00Z" GIT_COMMITTER_DATE="2026-11-18T11:00:00Z"
git checkout -q -b add-customer-tier
cat > shop/models.py <<'EOF'
from django.db import models


class Customer(models.Model):
    TIERS = [("standard", "Standard"), ("gold", "Gold")]

    email = models.EmailField(unique=True)
    lifetime_spend = models.PositiveIntegerField(default=0)
    tier = models.CharField(max_length=16, choices=TIERS, default="standard")


class Order(models.Model):
    customer = models.ForeignKey(Customer, on_delete=models.CASCADE)
    total = models.PositiveIntegerField()
    created_at = models.DateTimeField(auto_now_add=True)
EOF
cat > shop/migrations/0002_customer_tier.py <<'EOF'
from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [("shop", "0001_initial")]
    operations = [
        migrations.AddField(
            model_name="customer",
            name="tier",
            field=models.CharField(max_length=16, choices=[("standard", "Standard"), ("gold", "Gold")], default="standard"),
        ),
    ]
EOF
git add -A
git commit -qm "Customer tier column"

export GIT_AUTHOR_DATE="2026-11-20T14:30:00Z" GIT_COMMITTER_DATE="2026-11-20T14:30:00Z"
git checkout -q -b tier-badge
cat > shop/templates/account_header.html <<'EOF'
<header class="account">
  <span class="email">{{ customer.email }}</span>
  {% if customer.tier == "gold" %}<span class="badge badge-gold">Gold</span>{% endif %}
</header>
EOF
git add -A
git commit -qm "Show a Gold badge in the account header"

export GIT_AUTHOR_DATE="2026-11-21T09:15:00Z" GIT_COMMITTER_DATE="2026-11-21T09:15:00Z"
git checkout -q main
git checkout -q -b monthly-report-csv
cat > shop/reports.py <<'EOF'
import csv
import io

from shop.models import Order


def monthly_orders_csv(year, month):
    """One row per order placed in the month, for finance."""
    out = io.StringIO()
    writer = csv.writer(out)
    writer.writerow(["order_id", "customer_email", "total", "created_at"])
    orders = Order.objects.filter(created_at__year=year, created_at__month=month).select_related("customer")
    for o in orders.order_by("created_at"):
        writer.writerow([o.id, o.customer.email, o.total, o.created_at.isoformat()])
    return out.getvalue()
EOF
git add -A
git commit -qm "Monthly orders CSV for finance"

git checkout -q main
