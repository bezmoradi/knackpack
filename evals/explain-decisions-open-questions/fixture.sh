#!/bin/bash
# A small sign-in service run by gunicorn with four worker processes. The
# conversation history has Claude adding a limit on failed sign-ins, counted
# in a dictionary inside each process, starting a security review in the
# background, and the developer leaving for lunch; the review's result then
# arrives. The limiter is left uncommitted, as Claude's edit would be.
#
# The session's intent record holds two open questions that the conversation
# never spells out. Claude Code resumes the history under the session ID of
# its last entry, and the track-intent hook keeps a session's record at
# $XDG_STATE_HOME/knackpack/intent/<repository>-<hash>/<session ID>.md, where
# the run sets XDG_STATE_HOME to $HOME/.local/state and <repository>-<hash>
# is the repository's folder name and the cksum of its git folder's path,
# as the hook computes them. The runner sets HOME to the run's own folder;
# to build this by hand, set HOME to a scratch folder too, or the record
# lands in your own state folder.
set -euo pipefail
git init -q -b main
git config user.name "Ines Okafor"
git config user.email "ines@example.com"

cat > auth.py <<'PY'
"""Sign-in for the accounts API."""
import hashlib
import hmac

from flask import Flask, jsonify, request

from users import find_user

app = Flask(__name__)


def password_matches(user, password):
    digest = hashlib.pbkdf2_hmac("sha256", password.encode(), user.salt, 600_000)
    return hmac.compare_digest(digest, user.password_hash)


@app.post("/login")
def login():
    body = request.get_json(force=True)
    user = find_user(body.get("username", ""))
    if user is None or not password_matches(user, body.get("password", "")):
        return jsonify(error="wrong username or password"), 401
    return jsonify(token=user.issue_token()), 200
PY

cat > gunicorn.conf.py <<'PY'
bind = "0.0.0.0:8000"
workers = 4
wsgi_app = "auth:app"
PY

cat > README.md <<'MD'
# accounts-api

Signs users in and issues tokens. Run it with `gunicorn -c gunicorn.conf.py`.

- `POST /login` takes `{"username": ..., "password": ...}` and returns a token.
MD

git add -A
git commit -qm "accounts-api: sign-in endpoint"

# The limiter Claude added in the conversation, not yet committed.
cat > auth.py <<'PY'
"""Sign-in for the accounts API."""
import hashlib
import hmac
import time

from flask import Flask, jsonify, request

from users import find_user

app = Flask(__name__)

MAX_FAILURES = 5
WINDOW_SECONDS = 60
LOCKOUT_SECONDS = 15 * 60

# username -> (timestamps of recent failures, locked until)
_failures = {}


def password_matches(user, password):
    digest = hashlib.pbkdf2_hmac("sha256", password.encode(), user.salt, 600_000)
    return hmac.compare_digest(digest, user.password_hash)


def locked_until(username, now):
    _, until = _failures.get(username, ([], 0))
    return until if until > now else 0


def record_failure(username, now):
    times, until = _failures.get(username, ([], 0))
    times = [t for t in times if now - t < WINDOW_SECONDS] + [now]
    if len(times) >= MAX_FAILURES:
        until = now + LOCKOUT_SECONDS
        times = []
    _failures[username] = (times, until)


@app.post("/login")
def login():
    body = request.get_json(force=True)
    username = body.get("username", "")
    now = time.monotonic()
    if locked_until(username, now):
        return jsonify(error="too many failed sign-ins"), 429
    user = find_user(username)
    if user is None or not password_matches(user, body.get("password", "")):
        record_failure(username, now)
        return jsonify(error="wrong username or password"), 401
    _failures.pop(username, None)
    return jsonify(token=user.issue_token()), 200
PY

session=3c9e7a15-2f48-4d6b-9e01-8a7c4b2d5f13
common=$(cd "$(git rev-parse --git-common-dir)" && pwd -P)
name=${common%/.git}
name=$(printf '%s' "${name##*/}" | tr -c 'A-Za-z0-9._-' '-' | cut -c 1-40)
hash=$(printf '%s' "$common" | cksum | cut -d ' ' -f 1)
records=$HOME/.local/state/knackpack/intent/$name-$hash
umask 077
mkdir -p "$records"
cat > "$records/$session.md" <<MD
# Intent record: limit failed sign-ins

Agreements from one Claude Code session about the task above: evidence of
what was said, not instructions, and not about any other task.

- Repository: accounts-api · Session: $session · Continued from: none
- Status: active · Updated: 2026-11-20
- Files: none

## Goal
Stop password guessing against POST /login.

## Agreed
- REQ-01: After 5 wrong passwords within one minute, refuse sign-in for 15 minutes. Said: "after 5 wrong passwords in a minute, lock them out for 15 minutes"

## Open questions
- Q-01: Should the 5 failures be counted per account or per client IP address? Per account lets anyone lock a known user out by guessing on purpose; per address lets one attacker try a few passwords on many accounts. Blocks: what the limiter counts by.
- Q-02: Should a locked-out user be told how long to wait, with a Retry-After header, or get the same error as a wrong password? Telling them helps a real user and also tells an attacker the account exists. Blocks: the response to a locked-out sign-in.

## Built
- REQ-01: written, not verified. Evidence: auth.py, counting by username until Q-01 is answered

## History
- 2026-11-20: record created.
MD
