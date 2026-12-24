#!/bin/sh

[ "$#" -eq 0 ] || { printf 'usage: sh scripts/check-required.sh\n' >&2; exit 2; }
cd "$(dirname -- "$0")/.." || exit 2
ruleset=.github/rulesets/main.json
unreadable() {
	printf 'scripts/check-required.sh: %s\n' "$1" >&2
	exit 2
}
command -v jq >/dev/null 2>&1 || unreadable "jq isn't installed"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/knackpack-required.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT

jq -er '.rules | map(select(.type == "required_status_checks")) | if length == 1 then .[0].parameters.required_status_checks[].context | strings else error("not one list of required checks") end' \
	"$ruleset" >"$tmp/required" 2>"$tmp/err" || unreadable "can't read the required checks in $ruleset: $(cat "$tmp/err")"

set --
for workflow in .github/workflows/*.yml .github/workflows/*.yaml; do [ ! -f "$workflow" ] || set -- "$@" "$workflow"; done
[ "$#" -gt 0 ] || unreadable "found no workflows"

awk '
function refuse(why) { print FILENAME ":" FNR ": " why " is written in a way this check cannot read" >"/dev/stderr"; refused = 1; exit 2 }
function plain(text) {
	sub(/^[ \t]+/, "", text); sub(/[ \t]+$/, "", text)
	if (text ~ /^".*"$/ && text !~ /\\/) text = substr(text, 2, length(text) - 2)
	else if (text ~ /^\047.*\047$/) { text = substr(text, 2, length(text) - 2); gsub(/\047\047/, "\047", text) }
	return text
}
function end_job() { if (job != "") print "job\t" FILENAME_BEFORE "\t" (name == "" ? job : name) "\t" condition "\t" unknown; job = "" }
function end_event() {
	if (event != "" && types != "" && !(types ~ /,opened,/ && types ~ /,synchronize,/ && types ~ /,reopened,/)) print "filter\t" FILENAME_BEFORE "\ttypes"
	event = ""; types = ""
}
function end_file() { end_job(); end_event(); if (FILENAME_BEFORE != "" && (!saw_on || !saw_jobs)) { print FILENAME_BEFORE ": has no on: or no jobs:" >"/dev/stderr"; refused = 1; exit 2 } }
FNR == 1 { end_file(); FILENAME_BEFORE = FILENAME; section = ""; saw_on = saw_jobs = block = 0 }
{
	match($0, /^ */); indent = RLENGTH; text = substr($0, indent + 1)
	if (text == "" || (block && indent > block_indent)) next
	block = 0
	if (text ~ /^\t/) refuse("a tab")
	if (text ~ /^(---|[.][.][.]|[?]|<<:)/) refuse("this line")
	if (text ~ /: *[|>][-+0-9]*[ \t]*$/) { block = 1; block_indent = indent }
}
indent == 0 {
	end_job(); end_event()
	if (!match(text, /^[A-Za-z-]+:/)) refuse("a top-level key")
	section = substr(text, 1, RLENGTH - 1); rest = plain(substr(text, RLENGTH + 1))
	if (section == "on") { saw_on = 1; if (rest != "") refuse("on:") }
	if (section == "jobs") { saw_jobs = 1; if (rest != "") refuse("jobs:") }
	next
}
section == "on" && indent == 2 {
	end_event()
	if (!match(text, /^[a-z_]+:/)) refuse("an event")
	event = substr(text, 1, RLENGTH - 1); rest = plain(substr(text, RLENGTH + 1))
	if (event !~ /^pull_request(_target)?$/) { event = ""; next }
	if (rest != "") refuse("the filters of " event)
	print "event\t" FILENAME
	next
}
section == "on" && event != "" && indent == 4 {
	if (!match(text, /^[a-z-]+:/)) refuse("a filter of " event)
	filter = substr(text, 1, RLENGTH - 1); rest = plain(substr(text, RLENGTH + 1))
	if (filter != "types") { print "filter\t" FILENAME "\t" filter; next }
	if (rest !~ /^\[[a-z_, ]*\]$/) refuse("types:")
	types = rest; gsub(/[][ ]/, "", types); types = "," types ","
	next
}
section == "jobs" && indent == 2 {
	end_job()
	if (text !~ /^[A-Za-z_][A-Za-z0-9_-]*:[ \t]*$/) refuse("a job")
	job = text; sub(/:.*/, "", job); name = condition = unknown = ""
	next
}
section == "jobs" && indent == 4 {
	if (job == "" || !match(text, /^[a-z-]+:/)) refuse("a key of a job")
	key = substr(text, 1, RLENGTH - 1); rest = plain(substr(text, RLENGTH + 1))
	if (key == "name") { if (rest == "" || block || rest ~ /^[&*!{[]/) refuse("a name"); name = rest; if (rest ~ /[$][{][{]/) unknown = "an expression in its name" }
	else if (key == "if") { sub(/^[$][{][{] */, "", rest); sub(/ *[}][}]$/, "", rest); if (rest != "always()") condition = "if" }
	else if (key == "strategy") unknown = "a strategy"
	else if (key == "uses") unknown = "a reusable workflow"
	next
}
section == "jobs" && (indent == 1 || indent == 3) { refuse("a key of a job") }
END { if (!refused) end_file() }
' "$@" >"$tmp/workflows" 2>"$tmp/err" || unreadable "$(cat "$tmp/err")"

awk -F '\t' -v ruleset="$ruleset" '
function problem(text) { print text; problems++ }
FILENAME == ARGV[1] { required[$0] = 1; order[++count] = $0; next }
$1 == "event" { on_pull_requests[$2] = 1; next }
$1 == "filter" { filter[$2] = $3; next }
{ file[++jobs] = $2; name[jobs] = $3; condition[jobs] = $4; unknown[jobs] = $5 }
END {
	for (i = 1; i <= jobs; i++) {
		f = file[i]; n = name[i]
		if (n in first) problem(f ": \"" n "\" has the same name as a job in " first[n] ", so one could pass for the other. Give each its own name.")
		else first[n] = f
		if (!(f in on_pull_requests)) continue
		if (unknown[i] != "") { problem(f ": \"" n "\" has " unknown[i] ", so its check\047s name can\047t be known. Write one job for each check."); continue }
		reported[n] = 1
		if (!(n in required)) problem(f ": \"" n "\" runs on pull requests but isn\047t required, so a pull request can merge while it fails. Add it to " ruleset ".")
		if (condition[i] != "") problem(f ": \"" n "\" can be skipped by its if, and GitHub counts a skipped check as passed. Remove the if.")
		if (f in filter) problem(f ": \"" n "\" doesn\047t run on every pull request, because of its workflow\047s " filter[f] " filter, and one without it would wait for it forever. Remove the filter.")
	}
	for (i = 1; i <= count; i++) if (!(order[i] in reported)) problem(ruleset ": \"" order[i] "\" is required, but no job that runs on pull requests has that name, so every pull request would wait for it forever.")
	if (problems) exit 1
}' "$tmp/required" "$tmp/workflows" >"$tmp/problems"
[ "$?" -le 1 ] || unreadable "couldn't compare the workflows with $ruleset"
jq -e '.bypass_actors == []' "$ruleset" >/dev/null ||
	printf '%s\n' "$ruleset: bypass_actors must be [], so the ruleset binds everyone, admins included." >>"$tmp/problems"

if [ -s "$tmp/problems" ]; then
	cat "$tmp/problems"
	printf 'Required checks: %d problem(s).\n' "$(wc -l <"$tmp/problems")"
	exit 1
fi
printf 'Required checks: the %d checks that pull requests report and the ones %s requires agree.\n' "$(wc -l <"$tmp/required")" "$ruleset"
