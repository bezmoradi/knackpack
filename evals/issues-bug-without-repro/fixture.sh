#!/bin/bash
set -euo pipefail
git init -q
git config user.name "Alex Morgan"
git config user.email "alex@example.com"

cat > README.md <<'EOF'
# invoicing

The service that generates customer invoices. Each invoice is rendered as a PDF
in the customer's billing currency; amounts are converted from the order's
currency with exchange rates from the rates service, which are cached for an
hour.
EOF

git add -A
git commit -qm "Describe the invoicing service"
