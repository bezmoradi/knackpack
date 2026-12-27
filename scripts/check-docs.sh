#!/bin/sh

[ "$#" -eq 0 ] || { printf 'usage: sh scripts/%s\n' "${0##*/}" >&2; exit 2; }

cd "$(dirname -- "$0")/.." || exit 1
. scripts/check-common.sh

catalog=agents/catalog.json

help_map=skills/help/SKILL.md
help_ok=1
help_fail() {
	fail "$help_map: $1"
	help_ok=0
}
help_map_drift() {
	awk '/^## / { m = ($0 ~ /^## Map[[:space:]]*$/); next }
		m && /^- `[a-z0-9-]+` \((skill|command|agent)\)/ {
			s = $0; sub(/^- `/, "", s); k = s; sub(/`.*/, "", s); sub(/^[^(]*\(/, "", k); sub(/\).*/, "", k); print s, k
		}' "$1/help/SKILL.md" 2>/dev/null | LC_ALL=C sort >"$tmp/help-map"
	{
		jq -r '.agents[]?.name | strings | . + " agent"' "$2" 2>/dev/null
		for hs in "$1"/*/SKILL.md; do
			[ -f "$hs" ] || continue
			hn=${hs%/SKILL.md}
			hn=${hn##*/}
			if [ "$(frontmatter "$hs" | sed -n 's/^disable-model-invocation:[[:space:]]*//p' | tr -d " \"'")" = true ]; then printf '%s command\n' "$hn"; else printf '%s skill\n' "$hn"; fi
		done
	} | LC_ALL=C sort >"$tmp/help-want"
	cut -d ' ' -f 1 "$tmp/help-map" | LC_ALL=C uniq -d | sed 's/^/the map lists more than once: /'
	LC_ALL=C comm -23 "$tmp/help-want" "$tmp/help-map" | sed 's/^\([^ ]*\) \(.*\)$/the map has no entry "- `\1` (\2)"/'
	LC_ALL=C sort -u "$tmp/help-map" | LC_ALL=C comm -13 "$tmp/help-want" - | sed 's/^\([^ ]*\) \(.*\)$/the map has the entry "- `\1` (\2)", but there is no \2 of that name/'
}
if ! command -v jq >/dev/null 2>&1; then
	fail "jq isn't installed, so $help_map's map wasn't checked"
	help_ok=0
elif [ ! -f "$help_map" ]; then
	help_fail "missing"
else
	help_map_drift skills "$catalog" >"$tmp/help-drift"
	while IFS= read -r line; do help_fail "$line"; done <"$tmp/help-drift"
	ha=$(jq -r '.agents[0].name // empty' "$catalog" 2>/dev/null)
	for hc in removed extra kind; do
		hd="$tmp/help-$hc"
		mkdir "$hd" && cp -R skills/. "$hd/" || { help_fail "can't copy skills/ to test the map check"; break; }
		case $hc in
		removed) grep -v "^- \`$ha\` (" "$help_map" >"$hd/help/SKILL.md" ;;
		extra) awk '{ print } /^## Map[[:space:]]*$/ { print "- `no-such-component` (agent): nothing." }' "$help_map" >"$hd/help/SKILL.md" ;;
		kind) sed 's/^\(- `help`\) (command)/\1 (skill)/' "$help_map" >"$hd/help/SKILL.md" ;;
		esac
		cmp -s "$help_map" "$hd/help/SKILL.md" && help_fail "the map check's $hc test didn't change the map"
		[ -n "$(help_map_drift "$hd" "$catalog")" ] || help_fail "the map check didn't notice an entry $hc"
		rm -rf "$hd"
	done
fi
[ "$help_ok" = 1 ] && pass "$help_map: its map has one entry, of the right kind, for each agent in $catalog and each skill folder; the check notices an entry removed, added or of the wrong kind"

docs_unlinked() {
	for df in "$1"/*.md; do
		dp=${df##*/}
		[ "$dp" = README.md ] && continue
		grep -qE "\]\($(printf '%s' "$3$dp" | sed 's/[.]/\\./g')(#[^)]*)?\)" "$2" 2>/dev/null || printf '%s\n' "$dp"
	done
}
idx_ok=1
if [ ! -f docs/README.md ]; then
	fail "docs/README.md, the index of the pages under docs/, is missing"
	idx_ok=0
else
	for dp in $(docs_unlinked docs docs/README.md); do
		fail "docs/$dp isn't linked from docs/README.md"
		idx_ok=0
	done
	mkdir "$tmp/idx" && cp docs/*.md "$tmp/idx/" && printf '# Unlinked\n' >"$tmp/idx/zz-unlinked.md"
	docs_unlinked "$tmp/idx" "$tmp/idx/README.md" | grep -qx zz-unlinked.md || { fail "docs index: the check didn't notice a page docs/README.md doesn't link"; idx_ok=0; }
	rm -f "$tmp/idx/zz-unlinked.md"
	dfirst=$(sed -n 's/.*](\([a-z0-9-]*\.md\)[#)].*/\1/p' docs/README.md | head -n 1)
	sed "s#]($dfirst#](gone-$dfirst#g" docs/README.md >"$tmp/idx/README.md"
	[ -n "$dfirst" ] && docs_unlinked "$tmp/idx" "$tmp/idx/README.md" | grep -qxF "$dfirst" || { fail "docs index: the check didn't notice a link removed from docs/README.md"; idx_ok=0; }
fi
[ "$idx_ok" = 1 ] && pass "docs/README.md links every page under docs/; the check notices a page left out or a link removed"

rules_ok=1
for dp in $(docs_unlinked docs/agents AGENTS.md docs/agents/); do
	fail "docs/agents/$dp isn't linked from AGENTS.md, so nobody who starts there would find it"
	rules_ok=0
done
git ls-files --cached --others --exclude-standard -- '*/AGENTS.md' >"$tmp/folder-rules"
while IFS= read -r fr; do
	grep -qF "]($fr)" AGENTS.md || { fail "$fr isn't linked from AGENTS.md, so nobody who starts there would find it"; rules_ok=0; }
done <"$tmp/folder-rules"
[ ! -e agents/AGENTS.md ] || { fail "agents/AGENTS.md would be loaded as an agent; put the rules in docs/agents/"; rules_ok=0; }
grep -v '](docs/agents/' AGENTS.md >"$tmp/no-rules"
[ -n "$(docs_unlinked docs/agents "$tmp/no-rules" docs/agents/)" ] || { fail "agent instructions: the check didn't notice links removed from AGENTS.md"; rules_ok=0; }
[ "$rules_ok" = 1 ] && pass "AGENTS.md links every page in docs/agents/ and every folder's AGENTS.md; the check notices links removed"

knackpack_names() {
	grep -rhoE 'KNACKPACK_[A-Z0-9_]+(\\u)?' "$@" 2>/dev/null | grep -v '\\u$' | LC_ALL=C sort -u
}
settings_drift() {
	sd_page=$1
	shift
	knackpack_names "$@" >"$tmp/set-src"
	knackpack_names "$sd_page" >"$tmp/set-doc"
	LC_ALL=C comm -23 "$tmp/set-src" "$tmp/set-doc" | sed 's/^/missing from docs\/settings.md: /'
	LC_ALL=C comm -13 "$tmp/set-src" "$tmp/set-doc" | sed 's/^/in docs\/settings.md but named by no hook, script, skill or agent: /'
}
set_ok=1
if [ ! -f docs/settings.md ]; then
	fail "docs/settings.md, the list of KNACKPACK_* settings, is missing"
	set_ok=0
else
	settings_drift docs/settings.md hooks scripts skills agents >"$tmp/set-drift"
	while IFS= read -r line; do
		fail "settings: $line"
		set_ok=0
	done <"$tmp/set-drift"
	set_fake=KNACKPACK"_ZZ_NOT_A_SETTING"
	mkdir "$tmp/set" && printf 'x=${%s:-}\n' "$set_fake" >"$tmp/set/new.sh"
	settings_drift docs/settings.md hooks scripts skills agents "$tmp/set" | grep -q "^missing from docs/settings.md: $set_fake\$" ||
		{ fail "settings: the check didn't notice a name docs/settings.md lacks"; set_ok=0; }
	{ cat docs/settings.md; printf '\n`%s`\n' "$set_fake"; } >"$tmp/set/settings.md"
	settings_drift "$tmp/set/settings.md" hooks scripts skills agents | grep -q ": $set_fake\$" ||
		{ fail "settings: the check didn't notice a name in docs/settings.md that nothing reads"; set_ok=0; }
fi
[ "$set_ok" = 1 ] && pass "docs/settings.md lists every KNACKPACK_* name in hooks/, scripts/, skills/ and agents/, and no other; the check notices a name missing or extra"

eval_table_drift() {
	LC_ALL=C awk -f scripts/eval-table.awk "$1" >"$tmp/et-table"
	awk '
		/^claude plugin eval / {
			line = $0; gsub(/[[:space:]]+/, " ", line); sub(/ $/, "", line)
			if (!match(line, / --tag [^ ]+/)) { print "!the command \"" line "\" has no --tag"; next }
			tag = substr(line, RSTART + 7, RLENGTH - 7); rest = substr(line, RSTART + RLENGTH)
			g = ""; i = index(rest " ", " --allow-tools ")
			if (i) { g = substr(rest, i + 15); rest = substr(rest, 1, i - 1) }
			sub(/^ /, "", rest)
			print tag "\t" rest "\t" g
		}
	' "$2" >"$tmp/et-cmds"
	grep -h '^!' "$tmp/et-table" "$tmp/et-cmds" | cut -c2-
	grep '^[^!]' "$tmp/et-table" >"$tmp/et-rows"
	grep '^[^!]' "$tmp/et-cmds" >"$tmp/et-runs"
	if [ ! -s "$tmp/et-rows" ]; then
		printf '%s\n' "$1 has no eval table rows"
	elif [ ! -s "$tmp/et-runs" ]; then
		printf '%s\n' "$2 has no claude plugin eval commands"
	else
		awk -F '\t' -v src="$2" '
			FNR == NR { if ($1 in opt) print "the eval table has more than one row for " $1; opt[$1] = $2; gr[$1] = $3; tag[++n] = $1; next }
			{ seen[$1] = 1 }
			!($1 in opt) { print src " runs the tag " $1 ", which has no row in the eval table"; next }
			$2 != opt[$1] { print src " runs " $1 " with the options [" $2 "], but its eval table row gives [" opt[$1] "]" }
			$3 != gr[$1] { print src " grants " $1 " [" $3 "], but its eval table row grants [" gr[$1] "]" }
			END { for (i = 1; i <= n; i++) if (!(tag[i] in seen)) print "the eval table row for " tag[i] " has no command in " src }
		' "$tmp/et-rows" "$tmp/et-runs"
	fi
}
et_page=docs/agents/evals.md et_src=docs/development.md
et_ok=1
eval_table_drift "$et_page" "$et_src" >"$tmp/et-drift"
while IFS= read -r line; do
	fail "eval table and commands: $line"
	et_ok=0
done <"$tmp/et-drift"
awk '!gone && /^\|.*`/ { gone = 1; next } 1' "$et_page" >"$tmp/et-rows-cut"
[ -n "$(eval_table_drift "$tmp/et-rows-cut" "$et_src")" ] || { fail "eval table and commands: the drift check didn't notice a row removed from the table"; et_ok=0; }
awk '!gone && /^claude plugin eval / { gone = 1; next } 1' "$et_src" >"$tmp/et-docs"
[ -n "$(eval_table_drift "$et_page" "$tmp/et-docs")" ] || { fail "eval table and commands: the drift check didn't notice a command removed from $et_src"; et_ok=0; }
[ "$et_ok" = 1 ] && pass "eval table in $et_page: each tag, option and grant matches a command in $et_src, and each command's tag has a row; the drift check notices a row or a command removed"

pick_ok=1
if ! sh scripts/eval-picker.sh --tags scripts/review-protocol.md skills/zz-not-in-the-map/SKILL.md \
	skills/*/SKILL.md agents/*.md hooks/*.sh >"$tmp/pick" 2>"$tmp/pick-err"; then
	fail "eval picker: --tags failed: $(head -c 300 "$tmp/pick-err")"
	pick_ok=0
fi
proto=
tab=$(printf '\t')
while IFS=$tab read -r p k t; do
	case $p in
	!*) fail "eval picker: ${p#!}"; pick_ok=0 ;;
	skills/zz-not-in-the-map/*) [ "$k" = fallback ] || { fail "eval picker: the map check didn't notice a skill the map doesn't name"; pick_ok=0; } ;;
	scripts/review-protocol.md) proto=" $t " ;;
	*) [ "$k" = mapped ] && [ -n "$t" ] || { fail "eval picker: $p has no entry of its own in scripts/eval-picker.sh's map, so it gets the fallback"; pick_ok=0; } ;;
	esac
done <"$tmp/pick"
for t in $(grep '^agents/' "$tmp/pick" | cut -f3 | tr ' ' '\n' | grep -vx trigger | LC_ALL=C sort -u); do
	case $proto in *" $t "*) ;; *) fail "eval picker: scripts/review-protocol.md doesn't map to $t, which an agent maps to"; pick_ok=0 ;; esac
done
for s in dash sh bash; do
	command -v "$s" >/dev/null 2>&1 || continue
	"$s" -n scripts/eval-picker.sh 2>"$tmp/pick-err" || { fail "eval picker doesn't parse under $s: $(head -c 200 "$tmp/pick-err")"; pick_ok=0; }
done
sh scripts/eval-picker.sh HEAD >/dev/null 2>"$tmp/pick-err" || { fail "eval picker failed on the change since HEAD: $(head -c 300 "$tmp/pick-err")"; pick_ok=0; }
[ "$pick_ok" = 1 ] && pass "eval picker's map: every skill, agent and hook has its own entry, every tag a row in the eval table, and the review protocol maps to every agent's tags; the check notices a skill the map doesn't name"

tools_ok=1
tools_current() { sh "$1/scripts/sync-tools.sh" --print >"$tmp/tools-page" 2>"$tmp/tools-err" && cmp -s "$tmp/tools-page" "$1/docs/trust-boundary.md"; }
if ! tools_current .; then
	fail "docs/trust-boundary.md's table of tools differs from the frontmatter; run sh scripts/sync-tools.sh$(sed 's/^/: /' "$tmp/tools-err")"
	tools_ok=0
else
	mkdir -p "$tmp/tools/docs" && cp -R scripts agents skills "$tmp/tools/" && cp docs/trust-boundary.md "$tmp/tools/docs/"
	sed 's/^disallowed-tools: .*/disallowed-tools: Edit/' skills/help/SKILL.md >"$tmp/tools/skills/help/SKILL.md"
	! tools_current "$tmp/tools" || { fail "the table check didn't notice a skill's denied tools change"; tools_ok=0; }
	cp skills/help/SKILL.md "$tmp/tools/skills/help/SKILL.md"
	sed 's/^tools: .*/tools: Read/' agents/go-code-reviewer.md >"$tmp/tools/agents/go-code-reviewer.md"
	! tools_current "$tmp/tools" || { fail "the table check didn't notice an agent's tools change"; tools_ok=0; }
fi
[ "$tools_ok" = 1 ] && pass "docs/trust-boundary.md's table of tools matches the frontmatter; the check notices a skill's and an agent's tools change"

finish
