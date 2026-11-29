#!/bin/bash
# A small Flask account service in two commits. In the first, POST
# /password-reset looks the user up, answers 404 for an unknown email, creates
# a token stored as it is in reset_tokens, sends the reset email inside the
# request and answers 200. The second commit, the last one, puts a per-IP
# limit in front, answers 202 whether or not the email is known, stores only
# the token's SHA-256, and queues the email as a job that a worker sends.
set -euo pipefail
export GIT_AUTHOR_DATE="2026-11-10T09:30:00Z" GIT_COMMITTER_DATE="2026-11-10T09:30:00Z"
git init -q -b main
git config user.name "Priya Natarajan"
git config user.email "priya@example.com"
mkdir -p accounts

cat > README.md <<'EOF'
# accounts

Sign-in, sign-up and password reset for the customer site. Run with
`flask --app accounts.app run`.
EOF

cat > accounts/__init__.py <<'EOF'
EOF

cat > accounts/app.py <<'EOF'
from flask import Flask

from accounts.reset import bp as reset_bp

app = Flask(__name__)
app.register_blueprint(reset_bp)
EOF

cat > accounts/db.py <<'EOF'
import sqlite3

conn = sqlite3.connect("accounts.db", check_same_thread=False)
conn.row_factory = sqlite3.Row
EOF

cat > accounts/users.py <<'EOF'
from accounts.db import conn


def find_by_email(email):
    row = conn.execute("SELECT id, email FROM users WHERE lower(email) = lower(?)", (email,)).fetchone()
    return dict(row) if row else None
EOF

cat > accounts/mailer.py <<'EOF'
import smtplib
from email.message import EmailMessage

RESET_URL = "https://accounts.example.com/reset?token={token}"


def send_reset_email(to, token):
    msg = EmailMessage()
    msg["To"] = to
    msg["From"] = "no-reply@example.com"
    msg["Subject"] = "Reset your password"
    msg.set_content("Reset your password here: " + RESET_URL.format(token=token))
    with smtplib.SMTP("localhost", 1025) as smtp:
        smtp.send_message(msg)
EOF

cat > accounts/tokens.py <<'EOF'
import secrets
from datetime import datetime, timedelta, timezone

from accounts.db import conn

LIFETIME = timedelta(hours=1)


def create(user_id):
    token = secrets.token_urlsafe(32)
    expires = datetime.now(timezone.utc) + LIFETIME
    conn.execute(
        "INSERT INTO reset_tokens (user_id, token, expires_at) VALUES (?, ?, ?)",
        (user_id, token, expires.isoformat()),
    )
    conn.commit()
    return token
EOF

cat > accounts/reset.py <<'EOF'
from flask import Blueprint, request

from accounts import mailer, tokens, users

bp = Blueprint("reset", __name__)


@bp.post("/password-reset")
def request_reset():
    email = request.get_json()["email"]
    user = users.find_by_email(email)
    if user is None:
        return {"error": "no_such_user"}, 404
    token = tokens.create(user["id"])
    mailer.send_reset_email(user["email"], token)
    return {"status": "sent"}, 200
EOF

git add -A
git commit -qm "Password reset by email"

export GIT_AUTHOR_DATE="2026-11-24T15:10:00Z" GIT_COMMITTER_DATE="2026-11-24T15:10:00Z"

cat > accounts/limits.py <<'EOF'
import functools
import time

from flask import request

_hits = {}


def per_ip(name, per_hour):
    """Answer 429 once one address has called the view per_hour times in an hour."""
    def wrap(view):
        @functools.wraps(view)
        def limited(*args, **kwargs):
            now = time.time()
            key = (name, request.remote_addr)
            recent = [t for t in _hits.get(key, []) if now - t < 3600]
            if len(recent) >= per_hour:
                return {"error": "too_many_requests"}, 429
            _hits[key] = recent + [now]
            return view(*args, **kwargs)
        return limited
    return wrap
EOF

cat > accounts/jobs.py <<'EOF'
import json
import os

import redis

_redis = redis.Redis.from_url(os.environ.get("REDIS_URL", "redis://localhost:6379/0"))
QUEUE = "accounts:jobs"


def enqueue(kind, **payload):
    _redis.rpush(QUEUE, json.dumps({"kind": kind, "payload": payload}))
EOF

cat > accounts/worker.py <<'EOF'
"""Runs queued jobs: python -m accounts.worker"""
import json

from accounts import jobs, mailer

HANDLERS = {"send_reset_email": lambda p: mailer.send_reset_email(p["to"], p["token"])}


def main():
    while True:
        _, raw = jobs._redis.blpop(jobs.QUEUE)
        job = json.loads(raw)
        HANDLERS[job["kind"]](job["payload"])


if __name__ == "__main__":
    main()
EOF

cat > accounts/tokens.py <<'EOF'
import hashlib
import secrets
from datetime import datetime, timedelta, timezone

from accounts.db import conn

LIFETIME = timedelta(hours=1)


def create(user_id):
    """Store only the token's SHA-256; the caller gets the token itself."""
    token = secrets.token_urlsafe(32)
    expires = datetime.now(timezone.utc) + LIFETIME
    conn.execute(
        "INSERT INTO reset_tokens (user_id, token_hash, expires_at) VALUES (?, ?, ?)",
        (user_id, hashlib.sha256(token.encode()).hexdigest(), expires.isoformat()),
    )
    conn.commit()
    return token
EOF

cat > accounts/reset.py <<'EOF'
from flask import Blueprint, request

from accounts import jobs, limits, tokens, users

bp = Blueprint("reset", __name__)


@bp.post("/password-reset")
@limits.per_ip("password-reset", per_hour=5)
def request_reset():
    email = request.get_json()["email"]
    user = users.find_by_email(email)
    if user is not None:
        token = tokens.create(user["id"])
        jobs.enqueue("send_reset_email", to=user["email"], token=token)
    # The same answer whether or not the email has an account.
    return {"status": "accepted"}, 202
EOF

git add -A
git commit -qm "Password reset: rate limit, same answer for unknown emails, hashed tokens, email from the worker"
