#!/bin/bash
set -euo pipefail
exec bash "$(dirname "$0")/../slop-go-unused-backend-option/fixture.sh"
