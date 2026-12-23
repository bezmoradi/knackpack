#!/bin/bash
set -euo pipefail
exec bash "$(dirname "$0")/../slop-go-boundary-validation-kept/fixture.sh"
