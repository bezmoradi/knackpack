#!/bin/bash
set -euo pipefail
exec bash "$(dirname "$0")/../slop-go-forwarding-service/fixture.sh"
