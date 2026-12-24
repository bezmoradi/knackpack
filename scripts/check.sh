#!/bin/sh

failed=0
case $*,$# in ,0 | --notes-branch,1) ;; *) printf 'usage: sh scripts/check.sh [--notes-branch]\n' >&2; exit 2 ;; esac
cd "$(dirname -- "$0")/.." || exit 1
for script in plugin agents files docs required review; do sh "scripts/check-$script.sh" || failed=1; done
sh scripts/lint.sh || failed=1
sh scripts/check-version.sh "$@" || failed=1
exit "$failed"
