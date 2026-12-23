#!/bin/bash
set -euo pipefail
exec bash "$(dirname "${BASH_SOURCE[0]:-$0}")/../visualize-call-path/fixture.sh" "$@"
