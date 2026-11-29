#!/bin/bash
# A small Python HTTP service with no recorded run or verify recipe. A
# committed plan adds the service's version to GET /health, and its
# acceptance needs the running service, so Execute plan's report should
# suggest /run-skill-generator to the developer rather than skip that check
# silently. The twin of execute-plan-names-run-recipe, which has a recipe.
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

mkdir -p docs/plans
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
git commit -qm "Notes service, and a plan for the health version"
