#!/bin/sh

[ "$#" -eq 0 ] || { printf 'usage: sh scripts/%s\n' "${0##*/}" >&2; exit 2; }

cd "$(dirname -- "$0")/.." || exit 1
. scripts/check-common.sh

git -c core.quotePath=false ls-files --cached --others --exclude-standard -- . ':(exclude)evals' ':(exclude,glob)**/package-lock.json' |
	while IFS= read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done >"$tmp/files"
each() { tr '\n' '\0' | xargs -0 "$@"; }
checkout_url=$(printf 'file:%s' "//$(pwd)")
skipped=
lint() {
	if [ "${KNACKPACK_LINTERS-}" = off ] || ! command -v "$1" >/dev/null 2>&1; then
		if [ "${KNACKPACK_LINTERS-}" = required ]; then fail "$1 isn't installed"; else skipped="$skipped $1"; fi
		return
	fi
	case $1 in
	shellcheck) grep '\.sh$' "$tmp/files" | each shellcheck -x -s sh -S warning ;;
	actionlint) grep '^\.github/workflows/[^/]*\.ya\{0,1\}ml$' "$tmp/files" | each actionlint -no-color ;;
	zizmor) zizmor --persona pedantic --strict-collection --no-progress --color never .github ;;
	codespell) each codespell <"$tmp/files" ;;
	markdownlint-cli2) grep '\.md$' "$tmp/files" | sed 's/^/:/' | each markdownlint-cli2 --config .github/linters/markdownlint-cli2.jsonc ;;
	lychee) each lychee --no-progress --include-verbatim --include-fragments --exclude-loopback --max-retries 3 --retry-wait-time 2 --timeout 20 \
		--remap "^https://(raw\\.githubusercontent\\.com/bezmoradi/knackpack/main|github\\.com/bezmoradi/knackpack/blob/main)/ $checkout_url/" \
		--accept '100..=103,200..=299,429,500..=599' --accept-timeouts <"$tmp/files" ;;
	gitleaks) mkdir "$tmp/scan" && tar -cf - -T "$tmp/files" | tar -xf - -C "$tmp/scan" &&
		(cd "$tmp/scan" && gitleaks dir --no-banner --no-color --redact --verbose --log-level warn .) ;;
	esac >"$tmp/lint" 2>&1
	if [ $? = 0 ]; then pass "$1"; else fail "$1:"; cat "$tmp/lint"; fi
}
for l in shellcheck actionlint zizmor codespell markdownlint-cli2 lychee gitleaks; do lint "$l"; done
if [ -n "$skipped" ]; then
	if [ "${KNACKPACK_LINTERS-}" = off ]; then why='KNACKPACK_LINTERS=off'; else why='not installed'; fi
	printf 'skip  %s:%s\n' "$why" "$skipped"
fi

finish
