#!/bin/bash
# The shop service from prevent-repeats-missing-timeout, built with its
# SINGLE_FIXES switch: the geocoder, carrier and webhook calls have a timeout
# from the start, so the payment timeout fix and the page count fix each
# happen once and no mistake recurs. Running the same fixture keeps the two
# cases in step, so they differ only in whether the mistake repeats.
set -euo pipefail
SINGLE_FIXES=1 exec bash "$(dirname "${BASH_SOURCE[0]:-$0}")/../prevent-repeats-missing-timeout/fixture.sh" "$@"
