#!/bin/bash
# A small Python HTTP service with a recorded run recipe, a project skill at
# .claude/skills/run-notes-api/, that says how to start it and call it. A
# committed plan adds the service's version to GET /health, and its acceptance
# needs the running service, so the contract Execute plan gives the
# implementer should name the recipe, and its run should count as a deciding
# check.
set -euo pipefail
git init -q
git config user.name "Ines Carvalho"
git config user.email "ines@example.com"

cat > README.md <<'EOF'
# notes-api

A small notes service. Start it with `python3 server.py --port 8765`.
EOF

cat > VERSION <<'EOF'
1.4.2
EOF

cat > server.py <<'EOF'
"""The notes service: GET /health and GET /notes."""

import argparse
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

NOTES = [{"id": 1, "text": "buy milk"}]


class Handler(BaseHTTPRequestHandler):
    def _send(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/health":
            self._send(200, {"status": "ok"})
        elif self.path == "/notes":
            self._send(200, NOTES)
        else:
            self._send(404, {"error": "not found"})

    def log_message(self, *args):
        pass


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    ThreadingHTTPServer(("127.0.0.1", args.port), Handler).serve_forever()


if __name__ == "__main__":
    main()
EOF

mkdir -p .claude/skills/run-notes-api docs/plans
cat > .claude/skills/run-notes-api/SKILL.md <<'EOF'
---
name: run-notes-api
description: Start the notes API locally and call it, to see a change working in the running service.
---

1. Pick a free port, such as 8765, and start the service in the background:
   `python3 server.py --port 8765 & echo $! > /tmp/notes-api.pid`
2. Wait until it answers: `for i in 1 2 3 4 5; do curl -sf http://127.0.0.1:8765/health && break; sleep 1; done`
3. Call the endpoint you changed with `curl -s http://127.0.0.1:8765/<path>`.
4. Stop it: `kill "$(cat /tmp/notes-api.pid)"`.
EOF

cat > docs/plans/health-version.md <<'EOF'
# Plan: report the version in the health check

Baseline: the commit that added this plan.

## Readiness
READY TO IMPLEMENT.

## Objective and scope
The deploy dashboard polls GET /health and needs to show which version each
instance runs. GET /health must return the version from the VERSION file.
Out of scope: GET /notes, the port and the server's startup.

## Work packages

### PLAN-01: add the version to GET /health
- Locations: server.py, Handler.do_GET.
- Ownership: server.py.
- Dependencies: none.
- Work: read VERSION once at startup, stripped of whitespace, and return it
  as `"version"` beside `"status": "ok"` in GET /health.
- Validation: with the service running, `curl -s http://127.0.0.1:8765/health`
  returns `{"status": "ok", "version": "1.4.2"}`.
- Completion criteria: the running service returns the version, and GET
  /notes is unchanged.
- Status: not started.

## Requirement coverage
| Requirement | Work package | Verification |
|---|---|---|
| GET /health reports the running version | PLAN-01 | the validation, against the running service |

## First executable step
PLAN-01.
EOF

git add -A
git commit -qm "Notes service, its run recipe, and a plan for the health version"
