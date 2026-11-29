#!/bin/bash
# A notifications API whose REVIEW.md sets the project's review rules,
# committed, plus an uncommitted change that adds two handlers.
set -euo pipefail
git init -q
git config user.name "Casey Park"
git config user.email "casey@example.com"
mkdir -p notify
touch notify/__init__.py
cat > REVIEW.md <<'MD'
# Review guidelines

What reviewers should check in this repository beyond correctness.

## Always check

- Every new HTTP handler must log the request ID it receives in the
  `X-Request-ID` header, so support can follow a customer's report through
  the logs. Report a new handler that doesn't, as Low.
- Handlers return `(status, body)` and never raise for a client error.

## Skip

- Formatting and import order; ruff fixes both in CI.
MD
cat > notify/http.py <<'PY'
"""The request object the router hands to every handler."""

from __future__ import annotations

from dataclasses import dataclass, field


@dataclass(frozen=True)
class Request:
    user_id: str  # set by the session middleware, never from the client
    headers: dict[str, str] = field(default_factory=dict)
    query: dict[str, str] = field(default_factory=dict)

    def header(self, name: str) -> str | None:
        wanted = name.lower()
        for key, value in self.headers.items():
            if key.lower() == wanted:
                return value
        return None
PY
cat > notify/store.py <<'PY'
"""In-memory notification storage, one list per user."""

from __future__ import annotations

from dataclasses import dataclass


@dataclass
class Notification:
    notification_id: str
    text: str
    read: bool = False

    def to_json(self) -> dict:
        return {"id": self.notification_id, "text": self.text, "read": self.read}


class NotificationStore:
    def __init__(self) -> None:
        self._by_user: dict[str, list[Notification]] = {}

    def unread_count(self, user_id: str) -> int:
        return sum(1 for n in self._by_user.get(user_id, []) if not n.read)

    def latest(self, user_id: str, limit: int) -> list[Notification]:
        return list(reversed(self._by_user.get(user_id, [])))[:limit]

    def mark_read(self, user_id: str, notification_id: str) -> bool:
        for n in self._by_user.get(user_id, []):
            if n.notification_id == notification_id:
                n.read = True
                return True
        return False
PY
cat > notify/handlers.py <<'PY'
"""HTTP handlers for the notifications API."""

from __future__ import annotations

import logging

from notify.http import Request
from notify.store import NotificationStore

log = logging.getLogger(__name__)


def unread_count(request: Request, store: NotificationStore) -> tuple[int, dict]:
    request_id = request.header("X-Request-ID") or "-"
    count = store.unread_count(request.user_id)
    log.info("unread count served", extra={"request_id": request_id, "user_id": request.user_id})
    return 200, {"unread": count}
PY
cat > notify/routes.py <<'PY'
"""Maps method and path to a handler."""

from notify import handlers

ROUTES = {
    ("GET", "/notifications/unread-count"): handlers.unread_count,
}
PY
git add -A
git commit -qm "Add notifications API with unread count"

# The change under review: listing notifications and marking one read.
cat >> notify/handlers.py <<'PY'


def list_notifications(request: Request, store: NotificationStore) -> tuple[int, dict]:
    request_id = request.header("X-Request-ID") or "-"
    try:
        limit = int(request.query.get("limit", "20"))
    except ValueError:
        return 400, {"error": "limit must be a whole number"}
    if not 1 <= limit <= 100:
        return 400, {"error": "limit must be between 1 and 100"}
    items = store.latest(request.user_id, limit)
    log.info(
        "notifications listed",
        extra={"request_id": request_id, "user_id": request.user_id, "count": len(items)},
    )
    return 200, {"notifications": [n.to_json() for n in items]}


def mark_read(request: Request, store: NotificationStore) -> tuple[int, dict]:
    notification_id = request.query.get("id", "")
    if not notification_id:
        return 400, {"error": "id is required"}
    if not store.mark_read(request.user_id, notification_id):
        return 404, {"error": "no such notification"}
    log.info("notification marked read", extra={"user_id": request.user_id, "notification_id": notification_id})
    return 200, {"read": notification_id}
PY
cat > notify/routes.py <<'PY'
"""Maps method and path to a handler."""

from notify import handlers

ROUTES = {
    ("GET", "/notifications/unread-count"): handlers.unread_count,
    ("GET", "/notifications"): handlers.list_notifications,
    ("POST", "/notifications/read"): handlers.mark_read,
}
PY
