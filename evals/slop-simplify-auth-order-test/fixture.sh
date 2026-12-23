#!/bin/bash
set -euo pipefail
exec bash "$(dirname "$0")/../slop-go-auth-order-test-kept/fixture.sh"
