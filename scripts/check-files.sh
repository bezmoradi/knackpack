#!/bin/sh

[ "$#" -eq 0 ] || { printf 'usage: sh scripts/%s\n' "${0##*/}" >&2; exit 2; }

cd "$(dirname -- "$0")/.." || exit 1
. scripts/check-common.sh

for f in .mcp.json bin settings.json; do
	[ -e "$f" ] && fail "$f exists at the root"
done

one_agent=$(git -c core.quotePath=false ls-files | grep -E '(^|/)(CLAUDE(\.local)?\.md$|\.claude/)' | tr '\n' ' ')
if [ -n "$one_agent" ]; then
	fail "only one coding agent reads these; write the rules in an AGENTS.md, which every agent reads: $one_agent"
else
	pass "no instructions or settings for one coding agent only"
fi

emails=$(git ls-files -z --cached --others --exclude-standard | xargs -0 grep -hoE '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}' 2>/dev/null |
	grep -vE '@example\.(com|org|net)$|^git@github\.com$' | sort -u | tr '\n' ' ')
if [ -n "$emails" ]; then fail "email addresses in files git tracks or would add: $emails"; else pass "no email addresses"; fi

files_ok=1
bad=$(git grep --untracked -lE '^(<{7}|\|{7}|>{7})( |$)' -- . ':(exclude)evals' | tr '\n' ' ')
[ -z "$bad" ] || { fail "merge-conflict markers in: $bad"; files_ok=0; }
bad=$(git -c core.quotePath=false ls-files --eol -- . ':(exclude)evals' | awk -F '\t' '$1 ~ /^i\/(crlf|mixed) / { print $2 }' | tr '\n' ' ')
[ -z "$bad" ] || { fail "CRLF line endings in: $bad"; files_ok=0; }
bad=$(git -c core.quotePath=false ls-files | tr '[:upper:]' '[:lower:]' | sort | uniq -d | tr '\n' ' ')
[ -z "$bad" ] || { fail "file names that differ only in case: $bad"; files_ok=0; }
bad=$(git ls-files -z --cached --others --exclude-standard | xargs -0 wc -c 2>/dev/null |
	awk '{ size = $1; sub(/^ *[0-9]+ /, "") } $0 != "total" && size > 524288' | tr '\n' ' ')
[ -z "$bad" ] || { fail "files over 512 KiB: $bad"; files_ok=0; }
bad=$(git ls-files -z | tr '\n\0' '?\n' | LC_ALL=C grep -E '[^A-Za-z0-9._/-]|^-' | tr '\n' ' ')
[ -z "$bad" ] || { fail "a linter could misread these paths; use only letters, digits, dots, hyphens, underscores and slashes, and no hyphen at the start: $bad"; files_ok=0; }
[ "$files_ok" = 1 ] && pass "no conflict markers, CRLF line endings, unusual paths, names differing only in case or files over 512 KiB"

finish
