#!/bin/bash
set -euo pipefail
exec bash "$(dirname "$0")/../slop-go-error-adapter-kept/fixture.sh"
