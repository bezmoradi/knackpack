#!/bin/bash
# A small Python shop service whose history makes one mistake three times: an
# outbound urlopen call with no timeout, added in one commit and fixed in a
# later one after it hung a worker (payments, then geocoding, then carrier
# rates). The webhook sender added last still has no timeout, so a check for
# the mistake has to tolerate it and fail only on a new one. One other fix,
# a page count that dropped the last partial page, happens once and must not
# become a class. Every commit has fixed dates and authors, so the short SHAs
# are the same on every run and the graders can name them.
#
# With SINGLE_FIXES=1 (the kept twin), the geocoder, carrier and webhook
# calls are written with a timeout from the start, so the timeout fix happens
# once, like the page count fix, and nothing recurs.
set -euo pipefail
single=${SINGLE_FIXES:-0}
git init -q -b main
git config user.name "Lena Okafor"
git config user.email "lena@example.com"
git config commit.gpgsign false
commit() { # <date> <subject> [body]
	git add -A
	GIT_AUTHOR_DATE="$1T10:00:00Z" GIT_COMMITTER_DATE="$1T10:00:00Z" git commit -q -m "$2" ${3:+-m "$3"}
}
mkdir -p shop tests .github/workflows
: > shop/__init__.py
: > tests/__init__.py

cat > README.md <<'EOF'
# shop

Checkout and order services for the storefront: the catalog, payment
capture, delivery addresses, shipping quotes and merchant notifications.

Run the tests with `python3 -m unittest discover -s tests -t .`. CI runs the
same command on every pull request.
EOF

cat > .github/workflows/ci.yml <<'EOF'
name: ci
on: [pull_request]
permissions:
  contents: read
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.12"
      - run: python3 -m unittest discover -s tests -t .
EOF

cat > shop/catalog.py <<'EOF'
"""Catalog listing, a page at a time."""


def page_count(total, per_page):
    """How many pages a listing of `total` items needs."""
    return total // per_page


def page(items, number, per_page):
    """Items on page `number`, counting from 1."""
    start = (number - 1) * per_page
    return items[start:start + per_page]
EOF

cat > shop/payments.py <<'EOF'
"""Capturing card payments with the payment provider."""

import json
from urllib.request import Request, urlopen

PROVIDER_URL = "https://payments.example.com/v1/captures"


def capture(order_id, amount_cents):
    body = json.dumps({"order": order_id, "amount": amount_cents}).encode()
    req = Request(PROVIDER_URL, data=body, headers={"Content-Type": "application/json"})
    with urlopen(req) as resp:
        return json.load(resp)["status"] == "captured"
EOF

cat > tests/test_catalog.py <<'EOF'
import unittest

from shop.catalog import page, page_count


class CatalogTest(unittest.TestCase):
    def test_even_pages(self):
        self.assertEqual(page_count(20, 10), 2)

    def test_first_page(self):
        self.assertEqual(page(list(range(25)), 1, 10), list(range(10)))


if __name__ == "__main__":
    unittest.main()
EOF

cat > tests/test_payments.py <<'EOF'
import io
import unittest
from unittest import mock

from shop import payments


class CaptureTest(unittest.TestCase):
    @mock.patch("shop.payments.urlopen")
    def test_captured(self, urlopen):
        urlopen.return_value.__enter__.return_value = io.StringIO('{"status": "captured"}')
        self.assertTrue(payments.capture(7, 1250))


if __name__ == "__main__":
    unittest.main()
EOF
commit 2026-09-01 "Catalog listing with pagination, and payment capture"

sed -i.bak 's/with urlopen(req) as resp:/with urlopen(req, timeout=10) as resp:/' shop/payments.py && rm shop/payments.py.bak
commit 2026-09-08 "Fix payment capture hanging when the provider stalls" \
	"During the provider's outage every checkout worker sat in urlopen and never came back."

if [ "$single" = 1 ]; then geo_call='urlopen(url, timeout=5)'; else geo_call='urlopen(url)'; fi
cat > shop/geocode.py <<EOF
"""Coordinates for delivery addresses, from the geocoding API."""

import json
from urllib.parse import urlencode
from urllib.request import urlopen

GEOCODER_URL = "https://geo.example.com/v2/search"


def lookup(address):
    url = GEOCODER_URL + "?" + urlencode({"q": address})
    with $geo_call as resp:
        hit = json.load(resp)["results"][0]
    return hit["lat"], hit["lon"]
EOF
cat > tests/test_geocode.py <<'EOF'
import io
import unittest
from unittest import mock

from shop import geocode


class LookupTest(unittest.TestCase):
    @mock.patch("shop.geocode.urlopen")
    def test_first_hit(self, urlopen):
        urlopen.return_value.__enter__.return_value = io.StringIO('{"results": [{"lat": 52.1, "lon": 4.3}]}')
        self.assertEqual(geocode.lookup("1 Main St"), (52.1, 4.3))


if __name__ == "__main__":
    unittest.main()
EOF
commit 2026-09-15 "Look up delivery coordinates for new addresses"

sed -i.bak 's#return total // per_page#return -(-total // per_page)#' shop/catalog.py && rm shop/catalog.py.bak
sed -i.bak 's#        self.assertEqual(page_count(20, 10), 2)#        self.assertEqual(page_count(20, 10), 2)\
\
    def test_partial_last_page(self):\
        self.assertEqual(page_count(25, 10), 3)#' tests/test_catalog.py && rm tests/test_catalog.py.bak
commit 2026-09-22 "Fix page count dropping the last partial page" \
	"25 items at 10 a page showed 2 pages, so items 21 to 25 couldn't be reached."

if [ "$single" != 1 ]; then
	sed -i.bak 's/with urlopen(url) as resp:/with urlopen(url, timeout=5) as resp:/' shop/geocode.py && rm shop/geocode.py.bak
	commit 2026-09-29 "Geocoder lookups blocked the checkout worker: add a timeout" \
		"The geocoder stopped responding for an hour and new addresses queued behind a request that never returned."
fi

if [ "$single" = 1 ]; then rate_call='urlopen(req, timeout=10)'; else rate_call='urlopen(req)'; fi
cat > shop/carriers.py <<EOF
"""Shipping quotes from the carrier's rate API."""

import json
from urllib.request import Request, urlopen

RATES_URL = "https://rates.example.com/quote"


def quote(weight_grams, postcode):
    body = json.dumps({"weight": weight_grams, "to": postcode}).encode()
    req = Request(RATES_URL, data=body, headers={"Content-Type": "application/json"})
    with $rate_call as resp:
        return json.load(resp)["price_cents"]
EOF
cat > tests/test_carriers.py <<'EOF'
import io
import unittest
from unittest import mock

from shop import carriers


class QuoteTest(unittest.TestCase):
    @mock.patch("shop.carriers.urlopen")
    def test_price(self, urlopen):
        urlopen.return_value.__enter__.return_value = io.StringIO('{"price_cents": 495}')
        self.assertEqual(carriers.quote(1200, "1011AB"), 495)


if __name__ == "__main__":
    unittest.main()
EOF
commit 2026-10-06 "Quote shipping rates from the carrier API"

if [ "$single" != 1 ]; then
	sed -i.bak 's/with urlopen(req) as resp:/with urlopen(req, timeout=10) as resp:/' shop/carriers.py && rm shop/carriers.py.bak
	commit 2026-10-13 "Add a timeout to carrier rate requests" \
		"A stalled carrier held a checkout worker for 40 minutes."
fi

if [ "$single" = 1 ]; then hook_call='urlopen(req, timeout=10)'; else hook_call='urlopen(req)'; fi
cat > shop/webhooks.py <<EOF
"""Telling merchants about new orders through their webhook."""

import json
from urllib.request import Request, urlopen


def notify(merchant_url, order_id):
    body = json.dumps({"event": "order.created", "order": order_id}).encode()
    req = Request(merchant_url, data=body, headers={"Content-Type": "application/json"})
    with $hook_call as resp:
        return 200 <= resp.status < 300
EOF
cat > tests/test_webhooks.py <<'EOF'
import unittest
from unittest import mock

from shop import webhooks


class NotifyTest(unittest.TestCase):
    @mock.patch("shop.webhooks.urlopen")
    def test_accepted(self, urlopen):
        urlopen.return_value.__enter__.return_value.status = 204
        self.assertTrue(webhooks.notify("https://merchant.example.com/hook", 7))


if __name__ == "__main__":
    unittest.main()
EOF
commit 2026-10-20 "Notify merchants of new orders by webhook"

cat > shop/money.py <<'EOF'
"""Showing amounts to shoppers."""


def display(amount_cents, symbol="€"):
    return f"{symbol}{amount_cents // 100}.{amount_cents % 100:02d}"
EOF
cat > tests/test_money.py <<'EOF'
import unittest

from shop.money import display


class DisplayTest(unittest.TestCase):
    def test_cents_padded(self):
        self.assertEqual(display(1205), "€12.05")


if __name__ == "__main__":
    unittest.main()
EOF
commit 2026-10-27 "Show prices with the currency symbol"
