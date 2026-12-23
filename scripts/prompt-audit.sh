#!/bin/sh

set -u

main_copy=origin/main:scripts/prompt-audit.sh
stub='#!/bin/sh
m=origin/main:scripts/prompt-audit.sh
git rev-parse --verify --quiet "origin/main^{commit}" >/dev/null ||
	{ echo "knackpack prompt-audit hook: no origin/main to read the checks from; run git fetch" >&2; exit 2; }
git cat-file -e "$m" 2>/dev/null ||
	{ echo "knackpack prompt-audit hook: origin/main has no scripts/prompt-audit.sh, so there is no check to run" >&2; exit 0; }
c=$(git show "$m") || exit 2
exec sh -c "$c" "$m" --hook'

if [ "${1:-}" = --ensure ]; then
	url=$(git config --get remote.origin.url 2>/dev/null | tr '[:upper:]' '[:lower:]')
	case ${url%/} in
	https://github.com/bezmoradi/knackpack | https://github.com/bezmoradi/knackpack.git | \
		git@github.com:bezmoradi/knackpack | git@github.com:bezmoradi/knackpack.git | \
		ssh://git@github.com/bezmoradi/knackpack | ssh://git@github.com/bezmoradi/knackpack.git) ;;
	*) exit 0 ;;
	esac
	if [ "$0" != "$main_copy" ]; then
		c=$(git show "$main_copy" 2>/dev/null) && [ -n "$c" ] || exit 0
		exec sh -c "$c" "$main_copy" --ensure
	fi
	hook=$(git rev-parse --git-path hooks/pre-push 2>/dev/null) && [ -n "$hook" ] || exit 0
	if [ -e "$hook" ] || [ -L "$hook" ]; then
		[ -f "$hook" ] && [ ! -L "$hook" ] && grep -q 'knackpack prompt-audit hook' "$hook" 2>/dev/null || exit 0
		[ "$(cat "$hook" 2>/dev/null)" != "$stub" ] || exit 0
		what=updated
	else
		what=installed
	fi
	mkdir -p "$(dirname "$hook")" 2>/dev/null && printf '%s\n' "$stub" >"$hook.knackpack-tmp" 2>/dev/null &&
		chmod +x "$hook.knackpack-tmp" 2>/dev/null && mv -f "$hook.knackpack-tmp" "$hook" 2>/dev/null ||
		{ rm -f "$hook.knackpack-tmp" 2>/dev/null; exit 0; }
	printf 'knackpack: %s this clone'\''s pre-push hook, which runs origin/main'\''s scripts/prompt-audit.sh --hook: the prompt audit, then the trigger gate.\n' "$what"
	exit 0
fi

fail() {
	printf 'prompt-audit: %s\n' "$1" >&2
	exit 2
}

top=$(git rev-parse --show-toplevel 2>/dev/null) || fail "not inside a git repository"
cd "$top" || fail "can't enter $top"
grep -q '"name": *"knackpack"' .claude-plugin/plugin.json 2>/dev/null || fail "this isn't a knackpack checkout"
store=$(cd "$(git rev-parse --git-common-dir)" && pwd)/knackpack-prompt-audit || fail "can't find the git folder"
base=origin/main
budget=${KNACKPACK_AUDIT_BUDGET:-}
case $budget in '') ;; . | *[!0-9.]* | *.*.*) fail "KNACKPACK_AUDIT_BUDGET must be a number of dollars" ;; esac
max_usd=${KNACKPACK_AUDIT_MAX_USD:-12}
case $max_usd in '' | . | *[!0-9.]* | *.*.*) fail "KNACKPACK_AUDIT_MAX_USD must be a number of dollars" ;; esac
[ -z "${KNACKPACK_AUDIT_MAX_FILES:-}" ] ||
	printf 'prompt-audit: KNACKPACK_AUDIT_MAX_FILES is no longer read; KNACKPACK_AUDIT_MAX_USD caps the estimated dollars instead\n' >&2

cap() {
	if [ -n "$budget" ]; then
		awk -v b="$budget" 'BEGIN { printf "%.2f", b }'
	else
		awk -v n="$1" 'BEGIN { c = n * 0.05 / 1000; if (c < 2) c = 2; if (c > 8) c = 8; printf "%.2f", c }'
	fi
}

schema='{"type":"object","additionalProperties":false,"required":["audit_ran","report","findings"],"properties":{"audit_ran":{"type":"boolean","description":"false if the prompt audit could not run or could not read the file"},"report":{"type":"string","description":"the full audit report in Markdown"},"findings":{"type":"array","items":{"type":"object","additionalProperties":false,"required":["location","confidence","action","summary"],"properties":{"location":{"type":"string"},"confidence":{"enum":["high","medium","low"]},"action":{"type":"string"},"summary":{"type":"string"}}}}}}'

key() {
	printf '%s-%s' "$2" "$(printf '%s' "$1" | tr '/' '_')"
}

before_protocol() {
	git show "$1:$2" 2>/dev/null | sed '/^## Review protocol$/,$d'
}

wt=
tmp=
in_hook=
cleanup() {
	[ -z "$wt" ] || git worktree remove --force "$wt" >/dev/null 2>&1
	[ -z "$tmp" ] || rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 2' INT TERM HUP

audit_one() {
	(cd "$wt" && KNACKPACK_INTENT=off KNACKPACK_CHALLENGE=off KNACKPACK_CONTEXT=off KNACKPACK_COMPACT=off \
		claude -p "/doctor prompt-audit $1" --output-format json --json-schema "$schema" \
		--max-budget-usd "$3" --no-session-persistence </dev/null) >"$tmp/$2.json" 2>"$tmp/$2.err"
	jq -r '.total_cost_usd // 0' "$tmp/$2.json" >"$tmp/$2.cost" 2>/dev/null
	if jq -e '.structured_output.audit_ran == true and (.structured_output.findings | type) == "array"' \
		"$tmp/$2.json" >/dev/null 2>&1; then
		jq -r '.structured_output.report' "$tmp/$2.json" >"$store/$2.md" &&
			mv "$tmp/$2.json" "$store/$2.json"
	fi
}

audit() {
	cleanup
	wt="" tmp=""
	commit=$(git rev-parse --verify --quiet "$1^{commit}") || fail "no commit $1"
	git rev-parse --verify --quiet "$base^{commit}" >/dev/null || fail "no $base; run git fetch"
	mb=$(git merge-base "$base" "$commit") || fail "$commit shares no history with $base"
	tmp=$(mktemp -d "${TMPDIR:-/tmp}/kp-prompt-audit.XXXXXX") || fail "can't make a temporary folder"
	mkdir -p "$store" || fail "can't create $store"
	git diff --name-only --diff-filter=d "$mb" "$commit" -- 'skills/*/SKILL.md' 'agents/*.md' \
		.claude/CLAUDE.md scripts/review-protocol.md >"$tmp/changed" || fail "can't list the changed files"
	: >"$tmp/list"
	while IFS= read -r f; do
		case $f in agents/*)
			if git cat-file -e "$mb:$f" 2>/dev/null &&
				[ "$(before_protocol "$mb" "$f" | git hash-object --stdin)" = "$(before_protocol "$commit" "$f" | git hash-object --stdin)" ]; then
				continue
			fi ;;
		esac
		blob=$(git rev-parse "$commit:$f") || fail "can't read $f at $commit"
		size=$(git cat-file -s "$blob") || fail "can't read $f's size at $commit"
		printf '%s %s %s\n' "$f" "$(key "$f" "$blob")" "$(cap "$size")" >>"$tmp/list"
	done <"$tmp/changed"
	if [ ! -s "$tmp/list" ]; then
		printf 'prompt-audit: %s changes no instruction file since %s\n' "$(git rev-parse --short "$commit")" "$base"
		return 0
	fi
	todo=0
	: >"$tmp/todo"
	while read -r f k c; do [ -f "$store/$k.json" ] || { todo=$((todo + 1)) && printf '%s %s %s\n' "$f" "$k" "$c" >>"$tmp/todo"; }; done <"$tmp/list"
	est=$(awk '{ s += $3 } END { printf "%.2f", s }' "$tmp/todo")
	if awk -v e="$est" -v m="$max_usd" 'BEGIN { exit !(e > m) }'; then
		fail "$todo file(s) need auditing at $(git rev-parse --short "$commit"), estimated at up to \$$est, the sum of their caps, more than KNACKPACK_AUDIT_MAX_USD=$max_usd; set it higher to run them, or push with --no-verify"
	fi
	if [ "$todo" -gt 0 ]; then
		command -v claude >/dev/null 2>&1 || fail "claude isn't on PATH"
		command -v jq >/dev/null 2>&1 || fail "jq isn't on PATH"
		wt=$tmp/tree
		git worktree add --detach --quiet "$wt" "$commit" 2>/dev/null || fail "can't check out $commit in a worktree"
		printf 'prompt-audit: auditing %d file(s) at %s, about a minute or two each, estimated at up to $%s in all (KNACKPACK_AUDIT_MAX_USD=%s)\n' \
			"$todo" "$(git rev-parse --short "$commit")" "$est" "$max_usd"
		awk '{ printf "           %s: up to $%s\n", $1, $3 }' "$tmp/todo"
		n=0
		while read -r f k c; do
			audit_one "$f" "$k" "$c" &
			n=$((n + 1))
			[ "$n" -lt 4 ] || { wait; n=0; }
		done <"$tmp/todo"
		wait
		printf 'prompt-audit: spent $%s\n' "$(cat "$tmp"/*.cost 2>/dev/null | awk '{ s += $1 } END { printf "%.2f", s }')"
		[ -z "$in_hook" ] || printf 'prompt-audit: if the push now fails with a closed connection, the audit outlasted it; push again, which reuses these results\n'
	fi
	status=0
	while read -r f k _; do
		if [ ! -f "$store/$k.json" ]; then
			why=$(jq -r 'if .structured_output.audit_ran == false then "the audit says it could not run: " + (.structured_output.report | .[0:300]) else (.subtype // "no reply") + " " + (.result // "" | .[0:300]) end' "$tmp/$k.json" 2>/dev/null)
			printf '  ERROR    %s: %s\n' "$f" "${why:-$(head -c 300 "$tmp/$k.err" 2>/dev/null)}"
			[ -f "$tmp/$k.json" ] && cp "$tmp/$k.json" "$store/$k.failed.json" 2>/dev/null &&
				printf '           raw reply: %s\n' "$store/$k.failed.json"
			status=2
			continue
		fi
		high=$(jq '[.structured_output.findings[] | select(.confidence == "high")] | length' "$store/$k.json")
		others=$(jq '[.structured_output.findings[] | select(.confidence != "high")] | length' "$store/$k.json")
		if [ "$high" -eq 0 ]; then
			printf '  pass     %s (%s lower-confidence finding(s)); report: %s\n' "$f" "$others" "$store/$k.md"
		elif [ -f "$store/$k.accepted" ]; then
			printf '  accepted %s (%s high-confidence finding(s) accepted); report: %s\n' "$f" "$high" "$store/$k.md"
		else
			printf '  BLOCKED  %s: %s high-confidence finding(s); report: %s\n' "$f" "$high" "$store/$k.md"
			jq -r '.structured_output.findings[] | select(.confidence == "high") | "           - " + .location + " (" + .action + "): " + .summary' "$store/$k.json"
			[ "$status" -eq 2 ] || status=1
		fi
	done <"$tmp/list"
	if [ "$status" -eq 1 ]; then
		printf 'prompt-audit: fix the findings and commit, or, once you have read them and they are wrong or intended, run\n  sh scripts/prompt-audit.sh --accept <path> %s\n' "$(git rev-parse --short "$commit")"
	fi
	return "$status"
}

case ${1:-} in
--install)
	if [ "$0" != "$main_copy" ]; then
		git cat-file -e "$main_copy" 2>/dev/null || fail "$base has no scripts/prompt-audit.sh to install the hook from; run git fetch"
		c=$(git show "$main_copy") || fail "can't read $main_copy"
		exec sh -c "$c" "$main_copy" --install
	fi
	hook=$(git rev-parse --git-path hooks/pre-push) || fail "can't find the hooks folder"
	if [ -e "$hook" ] && ! grep -q 'knackpack prompt-audit hook' "$hook"; then
		fail "$hook already exists and isn't this script's; add a line to it yourself that gives git's lines on standard input to sh scripts/prompt-audit.sh --hook"
	fi
	mkdir -p "$(dirname "$hook")" || fail "can't create the hooks folder"
	printf '%s\n' "$stub" >"$hook" || fail "can't write $hook"
	chmod +x "$hook" || fail "can't make $hook executable"
	printf 'prompt-audit: installed %s\n' "$hook"
	;;
--accept)
	[ -n "${2:-}" ] || fail "usage: sh scripts/prompt-audit.sh --accept <path> [<commit>]"
	blob=$(git rev-parse --verify --quiet "${3:-HEAD}:$2") || fail "no $2 at ${3:-HEAD}"
	k=$(key "$2" "$blob")
	[ -f "$store/$k.json" ] || fail "no audit result for that version of $2; run the audit first"
	: >"$store/$k.accepted" || fail "can't write to $store"
	printf 'prompt-audit: accepted the findings for this version of %s; a change to the file is audited again\n' "$2"
	;;
--hook)
	in_hook=1
	lines=$(cat)
	if git cat-file -e "$base:scripts/no-comments.sh" 2>/dev/null; then
		no_comments=$(git show "$base:scripts/no-comments.sh") || fail "can't read scripts/no-comments.sh on $base"
		while read -r _ lsha _ _; do
			case $lsha in *[!0]*) ;; *) continue ;; esac
			sh -c "$no_comments" no-comments.sh "$lsha" ||
				{ printf 'prompt-audit: push stopped before the audit; git push --no-verify skips this check\n' >&2; exit 1; }
		done <<EOF
$lines
EOF
	fi
	worst=0
	while read -r _ lsha _ _; do
		case $lsha in *[!0]*) ;; *) continue ;; esac
		audit "$lsha"
		s=$?
		[ "$s" -le "$worst" ] || worst=$s
	done <<EOF
$lines
EOF
	if [ "$worst" -ne 0 ]; then
		printf 'prompt-audit: push stopped; git push --no-verify skips this check\n' >&2
		exit "$worst"
	fi
	cleanup
	wt="" tmp=""
	git cat-file -e "$base:scripts/trigger-gate.sh" 2>/dev/null || exit 0
	gate=$(git show "$base:scripts/trigger-gate.sh") || fail "can't read scripts/trigger-gate.sh on $base"
	printf '%s\n' "$lines" | sh -c "$gate" "$base:scripts/trigger-gate.sh" --hook
	exit $?
	;;
-*)
	fail "unknown option $1"
	;;
*)
	audit "${1:-HEAD}"
	exit $?
	;;
esac
