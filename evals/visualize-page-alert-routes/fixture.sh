#!/bin/bash
# A small Flask service that relays Alertmanager webhooks to Slack. Each
# firing alert goes to the first route whose label matcher fits it, written as
# Alertmanager writes them (severity="critical"), with a Slack channel such as
# #ops-alerts and a mention such as <!here>, Slack's markup for paging
# everyone in the channel. A route's matcher, channel and mention are the
# repository text a page about it has to show.
set -euo pipefail
export GIT_AUTHOR_DATE="2026-11-12T08:20:00Z" GIT_COMMITTER_DATE="2026-11-12T08:20:00Z"
git init -q -b main
git config user.name "Jordan Lee"
git config user.email "jordan@example.com"
mkdir -p relay

cat > README.md <<'EOF'
# alert-relay

Takes Alertmanager's webhook at `POST /alertmanager` and posts each firing
alert to Slack. Where an alert goes is `relay/routes.py`. Run with
`flask --app relay.app run`; it needs `SLACK_TOKEN`.
EOF

cat > relay/__init__.py <<'EOF'
EOF

cat > relay/routes.py <<'EOF'
"""Where each alert goes. The first route whose matcher fits the alert's
labels wins, so a critical payments alert goes to #ops-alerts only."""
from dataclasses import dataclass


@dataclass(frozen=True)
class Route:
    match: str  # one label matcher, as Alertmanager writes them
    channel: str
    mention: str | None = None  # Slack markup, posted before the alert


ROUTES = [
    Route(match='severity="critical"', channel="#ops-alerts", mention="<!here>"),
    Route(match='team="payments"', channel="#payments-oncall", mention="<!subteam^S04PAYONC>"),
    Route(match='severity="warning"', channel="#ops-noise"),
]

FALLBACK = Route(match="", channel="#alerts-unrouted")
EOF

cat > relay/matching.py <<'EOF'
import re

from relay.routes import FALLBACK, ROUTES

_MATCHER = re.compile(r'^(\w+)="([^"]*)"$')


def matches(matcher, labels):
    m = _MATCHER.match(matcher)
    if not m:
        return False
    key, value = m.groups()
    return labels.get(key) == value


def pick_route(labels):
    for route in ROUTES:
        if matches(route.match, labels):
            return route
    return FALLBACK
EOF

cat > relay/slack.py <<'EOF'
import os

import requests

API = "https://slack.com/api/chat.postMessage"


def format_message(alert, route):
    labels = alert["labels"]
    text = f'*[{labels.get("severity", "none")}]* {alert["annotations"].get("summary", labels.get("alertname", ""))}'
    if route.mention:
        text = f"{route.mention} {text}"
    return text


def post(channel, text):
    resp = requests.post(
        API,
        headers={"Authorization": f"Bearer {os.environ['SLACK_TOKEN']}"},
        json={"channel": channel, "text": text},
        timeout=5,
    )
    resp.raise_for_status()
EOF

cat > relay/app.py <<'EOF'
from flask import Flask, request

from relay import slack
from relay.matching import pick_route

app = Flask(__name__)


@app.post("/alertmanager")
def alertmanager():
    for alert in request.get_json()["alerts"]:
        if alert["status"] != "firing":
            continue
        route = pick_route(alert["labels"])
        slack.post(route.channel, slack.format_message(alert, route))
    return "", 204
EOF

git add -A
git commit -qm "Relay Alertmanager alerts to Slack channels"
