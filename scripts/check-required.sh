#!/bin/sh

[ "$#" -eq 0 ] || { printf 'usage: sh scripts/%s\n' "${0##*/}" >&2; exit 2; }

cd "$(dirname -- "$0")/.." || exit 1
. scripts/check-common.sh

if jq -e '.bypass_actors == []' .github/rulesets/main.json >/dev/null 2>&1; then
	pass "the ruleset lists no bypass actors"
else
	fail ".github/rulesets/main.json needs \"bypass_actors\": [], so the ruleset binds everyone, admins included"
fi

finish
