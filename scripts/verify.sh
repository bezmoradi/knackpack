#!/bin/sh

usage() {
	printf 'usage: sh scripts/verify.sh [--notes-branch]\n' >&2
	exit 2
}
case $#,${1-} in 0, | 1,--notes-branch) ;; *) usage ;; esac
cd "$(dirname -- "$0")/.." || exit 2
commit=$(git rev-parse HEAD) && changes=$(git status --porcelain --untracked-files=all) || exit 2
tmp=$(mktemp -d "${TMPDIR:-/tmp}/knackpack-verify.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT
trap 'printf "verify: interrupted\n" >&2; exit 1' HUP INT TERM

snapshot() {
	git rev-parse HEAD && git status --porcelain --untracked-files=all && git diff --binary && git diff --binary --cached &&
		git ls-files -z --others --exclude-standard | xargs -0 cksum
}
unchanged() { snapshot >"$tmp/after" && diff "$tmp/before" "$tmp/after"; }
snapshot >"$tmp/before" || exit 2

missing() {
	for program in "$@"; do
		command -v "$program" >/dev/null 2>&1 || { printf "%s isn't installed" "$program"; return; }
	done
}
no_jq=$(missing jq)
no_curl=$(missing curl)
no_claude=$(missing claude jq dash)
no_docker=$(missing docker)
[ -n "$no_docker" ] || docker info >/dev/null 2>&1 || no_docker="Docker isn't running"
not_committed=
[ -z "$changes" ] || not_committed="the checkout has uncommitted changes, and this check reads commits"

passed=0 failed=0 not_run=0
result() { printf '%s\n' "$1" | tee -a "$tmp/results"; }
check() {
	name=$1 reason=$2
	shift 2
	repeat=$*
	[ "$1" != unchanged ] || repeat='git status && git diff'
	if [ -n "$reason" ]; then
		not_run=$((not_run + 1))
		result "NOT RUN  $name: $reason. Repeat: $repeat"
		return
	fi
	began=$(date +%s)
	"$@" >"$tmp/output" 2>&1 </dev/null
	status=$?
	seconds=$(($(date +%s) - began))
	if [ "$status" = 0 ]; then
		passed=$((passed + 1))
		result "PASS     $name (${seconds}s)"
	else
		failed=$((failed + 1))
		cat "$tmp/output"
		result "FAIL     $name (${seconds}s). Repeat: $repeat"
	fi
}

printf 'verify: checking %s%s\n' "$commit" "${changes:+, with uncommitted changes}"
check 'No test files or testdata' '' sh scripts/lint.sh tests
check Files '' sh scripts/check-files.sh
check Spelling "$no_curl" sh scripts/lint.sh spelling
check actionlint "$no_docker" sh scripts/lint.sh actionlint
check zizmor "$no_docker" sh scripts/lint.sh zizmor
check Shell "$no_docker" sh scripts/lint.sh shell
check Markdown "$no_docker" sh scripts/lint.sh markdown
check Links "$no_docker" sh scripts/lint.sh links
check 'Secrets in the whole history' "${no_curl:-$not_committed}" sh scripts/lint.sh secrets
check 'No comments' '' sh scripts/no-comments.sh
check 'Required checks' "$no_jq" sh scripts/check-required.sh
check 'Agents and skills' "$no_jq" sh scripts/check-agents.sh
check 'Documentation tables' "$no_jq" sh scripts/check-docs.sh
check 'Version and changelog' "$no_jq" sh scripts/check-version.sh "$@"
check 'Review limits' '' sh scripts/check-review.sh
check Plugin "$no_claude" sh scripts/check-plugin.sh
check 'The checkout is as it was' '' unchanged

printf '\nverify: %d passed, %d failed, %d not run\n' "$passed" "$failed" "$not_run"
cat "$tmp/results"
printf 'Only GitHub can run: the Claude review, Linked issue, Workflow guard.\n'
if [ "$((failed + not_run))" = 0 ]; then
	printf 'verify: everything passed\n'
else
	printf 'verify: not everything passed\n'
	exit 1
fi
