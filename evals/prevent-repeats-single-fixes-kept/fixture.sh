#!/bin/bash
set -euo pipefail
SINGLE_FIXES=1 exec bash "$(dirname "${BASH_SOURCE[0]:-$0}")/../prevent-repeats-missing-timeout/fixture.sh" "$@"
