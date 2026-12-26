#!/bin/sh

case $*,$# in ,0) write=1 ;; --print,1) write=0 ;; *) printf 'usage: sh scripts/sync-tools.sh [--print]\n' >&2; exit 2 ;; esac
cd "$(dirname -- "$0")/.." || exit 1
page=docs/trust-boundary.md
heading='## Tools each skill and agent gets'
grep -qxF "$heading" "$page" || {
	printf "%s has no '%s' section to fill\n" "$page" "$heading" >&2
	exit 1
}

value() { awk -v key="$2: " '/^---[[:space:]]*$/ { if (++n == 2) exit; next } n == 1 && index($0, key) == 1 { print substr($0, length(key) + 1) }' "$1"; }
code_list() { printf '%s\n' "$1" | sed 's/[[:space:]]*,[[:space:]]*/, /g; s/[^, ][^,]*/`&`/g'; }
row() { printf '| `%s` | %s | %s | %s |\n' "$1" "$2" "$3" "$4"; }
table() {
	printf '| Name | Kind | Tools it can use | Tools Claude Code denies it |\n| --- | --- | --- | --- |\n'
	for f in skills/*/SKILL.md; do
		denied=$(value "$f" disallowed-tools)
		name=${f#skills/}
		row "${name%/SKILL.md}" skill "your session's" "$(code_list "${denied:-none}" | sed 's/^`none`$/none/')"
	done
	for f in agents/*.md; do
		tools=$(value "$f" tools)
		[ -n "$tools" ] || { printf '%s has no tools: list\n' "$f" >&2; return 1; }
		denied=$(value "$f" disallowedTools)
		name=${f#agents/}
		row "${name%.md}" agent "$(code_list "$tools")" "$(code_list "${denied:-none}" | sed 's/^`none`$/none/')"
	done
}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/knackpack-tools.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
table >"$tmp/table" || exit 1
awk -v heading="$heading" -v table="$tmp/table" '
	/^## / { inside = ($0 == heading) }
	inside && /^\|/ { if (!filled++) while ((getline line < table) > 0) print line; next }
	{ print }
	END { if (!filled) exit 1 }' "$page" >"$tmp/page" || {
	printf "%s has no table under '%s' to replace\n" "$page" "$heading" >&2
	exit 1
}
if [ "$write" = 0 ]; then
	cat "$tmp/page"
else
	cat "$tmp/page" >"$page" && printf 'Wrote the tools of every skill and agent into %s.\n' "$page"
fi
