#!/bin/sh

notes=0
case $*,$# in
,0) ;;
--notes-branch,1) notes=1 ;;
*) printf 'usage: sh scripts/check-version.sh [--notes-branch]\n' >&2; exit 2 ;;
esac
notes_skipped=

cd "$(dirname -- "$0")/.." || exit 1
. scripts/check-common.sh

higher() {
	printf '%s\n%s\n' "$1" "$2" | awk -F. '
		NR == 1 { for (i = 1; i <= 3; i++) a[i] = $i + 0; next }
		{ for (i = 1; i <= 3; i++) { if (a[i] > $i + 0) exit 0; if (a[i] < $i + 0) exit 1 }; exit 1 }'
}

words='one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty'
word() { set -- "$1" $words; i=$1; shift; [ "$i" -ge 1 ] && [ "$i" -le 20 ] && eval "printf '%s' \"\${$i}\"" || printf '%s' "$i"; }
n=$(find agents -maxdepth 1 -name '*.md' | wc -l | tr -d ' ')
skills_n=$(find skills -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')
hooks_n=$(jq '.hooks | length' hooks/hooks.json 2>/dev/null)
counts_ok=1
nums=$(printf '%s' "$words" | tr ' ' '|')
{
	grep -ohiE "(^|[^a-z])($nums) (skills|review agents|agents|agent files|hooks)" README.md docs/*.md
	grep -oiE "(^|[^a-z])($nums) agent files" .claude/CLAUDE.md
} | sed 's/^[^a-zA-Z]*//' >"$tmp/counts"
if [ "$notes" = 1 ]; then
	notes_skipped="$notes_skipped, the counts of skills, agents and hooks in the README, docs/ and CLAUDE.md"
	: >"$tmp/counts"
	counts_ok=0
fi
while read -r w noun rest; do
	case $noun in skills) want=$(word "$skills_n") ;; review | agents | agent) want=$(word "$n") ;; hooks) want=$(word "$hooks_n") ;; esac
	[ "$(printf '%s' "$w" | tr '[:upper:]' '[:lower:]')" = "$want" ] || { fail "README.md, docs/ or CLAUDE.md says \"$w $noun${rest:+ $rest}\", but there are $want"; counts_ok=0; }
done <"$tmp/counts"
[ -s "$tmp/counts" ] || [ "$notes" = 1 ] || { fail "README.md and docs/ name no counts of skills, agents or hooks"; counts_ok=0; }
[ "$counts_ok" = 1 ] && pass "counts in README.md and docs/: $skills_n skills, $n agents, $hooks_n hooks"

ncases=$(find evals -mindepth 1 -maxdepth 1 -type d ! -name results ! -name '.*' | wc -l | tr -d ' ')
if [ "$notes" = 1 ]; then
	notes_skipped="$notes_skipped, docs/limitations.md's count of eval cases"
else
	grep -q "An eval suite of $ncases cases" docs/limitations.md || { fail "docs/limitations.md doesn't say \"An eval suite of $ncases cases\""; }
fi

heads_ok=1
heads=$(grep -E '^## ' CHANGELOG.md)
bad=$(printf '%s\n' "$heads" | grep -vE '^## [0-9]+\.[0-9]+\.[0-9]+ \([0-9]{4}-[0-9]{2}-[0-9]{2}\)$' | head -n 1)
[ -z "$bad" ] || { fail "CHANGELOG.md heading isn't \"## <version> (<date>)\": $bad"; heads_ok=0; }
top=$(printf '%s\n' "$heads" | head -n 1 | cut -d ' ' -f 2)
why=
[ "$notes" = 0 ] || why="; a notes branch leaves the entry and the bump to the step that combines it with the others"
[ "$top" = "$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' .claude-plugin/plugin.json)" ] ||
	{ fail "CHANGELOG.md's newest entry is $top, not the version in .claude-plugin/plugin.json$why"; heads_ok=0; }
prev=
for v in $(printf '%s\n' "$heads" | cut -d ' ' -f 2); do
	[ -z "$prev" ] || higher "$prev" "$v" || { fail "CHANGELOG.md lists $v after $prev, not newest first"; heads_ok=0; }
	prev=$v
done
[ "$heads_ok" = 1 ] && pass "CHANGELOG.md's headings"

cur=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' .claude-plugin/plugin.json)
pub=$(git show origin/main:.claude-plugin/plugin.json 2>/dev/null | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
if [ -z "$pub" ]; then
	fail "can't read the version on origin/main"
elif [ "$cur" != "$pub" ] && ! higher "$cur" "$pub"; then
	fail "version $cur is lower than origin/main's $pub"
elif [ "$notes" = 1 ]; then
	notes_skipped="the check that the version changed since origin/main$notes_skipped"
elif [ "$cur" = "$pub" ] && { ! git diff --quiet origin/main -- . ':(exclude).github' || [ -n "$(git ls-files --others --exclude-standard -- . ':(exclude).github')" ]; }; then
	fail "the plugin changed since origin/main but its version is still $cur"
else
	pass "version $cur (origin/main has $pub)"
fi

find .changes -type f 2>/dev/null | LC_ALL=C sort >"$tmp/notes"
nnotes=$(wc -l <"$tmp/notes" | tr -d ' ')
if [ "$notes" = 1 ]; then
	if [ "$nnotes" = 0 ]; then
		fail "--notes-branch needs a change note in .changes/, such as .changes/<branch>.md, but there's none"
	else
		pass "--notes-branch: $nnotes change note(s) in .changes/"
	fi
elif [ "$nnotes" != 0 ]; then
	fail "change notes are left in the tree: $(paste -sd ' ' "$tmp/notes"); fold them into CHANGELOG.md's entry, bump the version once, recount, and delete .changes/"
else
	pass "no change notes left in .changes/"
fi
bad=$(grep -rlF -e '--notes-branch' .github 2>/dev/null | paste -sd ' ' -)
[ -z "$bad" ] || fail "only a developer may pass --notes-branch, but these files under .github/ name it: $bad"

[ -z "$notes_skipped" ] || printf 'skip  --notes-branch: %s. The step that combines the branches bumps the version, writes the entry and recounts; CI runs without --notes-branch.\n' "${notes_skipped#, }"
finish
