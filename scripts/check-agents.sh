#!/bin/sh

[ "$#" -eq 0 ] || { printf 'usage: sh scripts/%s\n' "${0##*/}" >&2; exit 2; }

cd "$(dirname -- "$0")/.." || exit 1
. scripts/check-common.sh

tool_is() { printf '%s\n' "$tools" | sed 's/([^)]*)//g' | tr ', \t' '\n\n\n' | grep -Ex "$1" >/dev/null; }
agents_ok=1
brief_ok=1
n=0
for f in agents/*.md; do
	n=$((n + 1))
	name=${f#agents/}
	name=${name%.md}
	frontmatter "$f" >"$tmp/fm"
	tools=$(sed -n 's/^tools:[[:space:]]*//p' "$tmp/fm")
	[ -n "$tools" ] || { fail "$name has no tools: list"; agents_ok=0; }
	case $tools in *\[* | *\]* | *\"* | *\'*)
		fail "$name: write tools: as a plain comma-separated list, which this check can read"
		agents_ok=0
		;;
	esac
	tool_is 'Edit|Write|NotebookEdit|MultiEdit' && { fail "$name has a file-editing tool"; agents_ok=0; }
	if tool_is 'Agent|Task'; then
		case $name in adversarial-reviewer | security-reviewer | architecture-reviewer) ;; *) fail "$name has the Agent tool"; agents_ok=0 ;; esac
		body "$f" | sed '/^## Review protocol$/,$d' | grep -qF 'Unless your brief says the caller adjudicates' || {
			fail "$name starts the adjudicator even when its brief says the caller adjudicates"
			brief_ok=0
		}
		body "$f" | sed '/^## Review protocol$/,$d' | tr '\n' ' ' | grep -qF 'adjudicator is the only agent you ever start' || {
			fail "$name has the Agent tool but its instructions don't say the adjudicator is the only agent it starts"
			agents_ok=0
		}
	elif [ "$name" != adjudicator ]; then
		grep -qF "This reviewer doesn't adjudicate its own findings, so once it reports, offer the user an independent check" "$tmp/fm" || {
			fail "$name can't start the adjudicator, so its description must ask Claude to offer the user the adjudicator's check of each Critical or High finding"
			agents_ok=0
		}
	fi
	grep -qx 'omitClaudeMd: true' "$tmp/fm" || { fail "$name lacks omitClaudeMd: true"; agents_ok=0; }
	body "$f" | sed '/^## Review protocol$/,$d' | grep -qF "\`$name.md\`" || {
		fail "$name doesn't name its report file, \`$name.md\`, above the review protocol"
		agents_ok=0
	}
	sed -n '/^## Review protocol$/,$p' "$f" >"$tmp/protocol"
	cmp -s "$tmp/protocol" scripts/review-protocol.md || {
		fail "$name's review protocol differs from scripts/review-protocol.md; edit that file and run sh scripts/sync-protocol.sh"
		agents_ok=0
	}
done
[ "$agents_ok" = 1 ] && pass "agents: tools, omitClaudeMd, report file names and the review protocol's source"

if command -v sha256sum >/dev/null 2>&1; then
	sha256() { sha256sum | cut -c1-64; }
elif command -v shasum >/dev/null 2>&1; then
	sha256() { shasum -a 256 | cut -c1-64; }
else
	sha256() { return 1; }
fi
fence_problems() {
	rm -rf "$2" && mkdir "$2" || {
		echo "can't make a folder to check its recipe blocks"
		return
	}
	: >"$2/list"
	LC_ALL=C awk -v d="$2" '
		inb { if ($0 == "```") { close(out); inb = 0 } else print > out; next }
		/^```[A-Za-z0-9_+-]* file=[^ ]+ sha256=[0-9a-f]+$/ {
			n++; out = d "/b" n; inb = 1; printf "" > out
			name = $2; sub(/^file=/, "", name); dig = $3; sub(/^sha256=/, "", dig)
			printf "%s\t%s\t%s\n", n, name, dig >> (d "/list"); next
		}
		$0 == "```json code-health-snapshot" { s++; out = d "/snapshot"; inb = 1; printf "" > out; next }
		END {
			if (inb) print "a recipe or snapshot block opened in it never closes"
			if (s > 1) print "it has " s " code-health-snapshot blocks, not one"
		}
	' "$1"
	ftab=$(printf '\t')
	cut -f2 "$2/list" | LC_ALL=C sort | LC_ALL=C uniq -d | sed 's/^/more than one recipe block is named /'
	while IFS="$ftab" read -r i nm dg; do
		[ ${#dg} = 64 ] || echo "the recipe block $nm has a sha256 of ${#dg} hex digits, not 64"
		got=$(sha256 <"$2/b$i") || {
			echo "neither sha256sum nor shasum is installed, so the recipe block $nm wasn't checked"
			continue
		}
		[ "$got" = "$dg" ] || echo "the recipe block $nm hashes to $got, not the $dg on its fence"
	done <"$2/list"
	[ -f "$2/snapshot" ] || return 0
	if ! command -v jq >/dev/null 2>&1; then
		echo "jq isn't installed, so its code-health-snapshot block wasn't checked"
	elif ! jq -s . "$2/snapshot" >/dev/null 2>&1; then
		echo "its code-health-snapshot block doesn't parse as JSON"
	else
		jq -R -n '[inputs | split("\t") | {key: .[1], value: .[2]}] | from_entries' "$2/list" >"$2/digests.json"
		jq -r -s --slurpfile d "$2/digests.json" '
			def says(m): "its code-health-snapshot block \(m)";
			if length != 1 then says("holds \(length) JSON values, not one") else .[0] |
			if type != "object" then says("is not a JSON object") else
				(keys as $k | ["dirty", "findings", "recipes", "revision", "schema_version", "scope", "shallow", "tree", "window"] as $w |
					if $k != $w then says("has the keys \($k | join(" ")), not \($w | join(" "))") else empty end),
				(if .schema_version != 1 then says("has schema_version \(.schema_version | tojson), not 1") else empty end),
				(if (.recipes | type) != "array" or (.recipes | length) == 0 then says("lists no recipes") else
					(.recipes[] | (if type == "object" then . else {} end) as $r |
						($r.name | if type == "string" then . else "" end) as $nm |
						if ($d[0] | has($nm) | not) then says("names the recipe \($r.name | tojson), which has no block")
						elif $r.sha256 != $d[0][$nm] then says("gives \($nm) the sha256 \($r.sha256 | tojson), not the \($d[0][$nm]) on its block")
						else empty end)
				end)
			end end
		' "$2/snapshot" 2>&1
	fi
}
fence_ok=1
fence_blocks=0
fence_snaps=0
fence_first=
for f in agents/*.md; do
	fence_problems "$f" "$tmp/fence" >"$tmp/fence-out"
	while IFS= read -r line; do
		fail "$f: $line"
		fence_ok=0
	done <"$tmp/fence-out"
	fence_blocks=$((fence_blocks + $(wc -l <"$tmp/fence/list")))
	if [ -f "$tmp/fence/snapshot" ]; then
		fence_snaps=$((fence_snaps + 1))
		[ -n "$fence_first" ] || [ ! -s "$tmp/fence/list" ] || fence_first=$f
	fi
done
if [ "$fence_ok" = 1 ] && [ -n "$fence_first" ]; then
	LC_ALL=C awk 'f == 1 { c = substr($0, 1, 1); $0 = (c == "#" ? "%" : "#") substr($0, 2); f = 2 }
		f == 0 && /^```[A-Za-z0-9_+-]* file=[^ ]+ sha256=[0-9a-f]+$/ { f = 1 } { print }' "$fence_first" >"$tmp/fence-block.md"
	LC_ALL=C awk 'f == 1 { i = index($0, "\"sha256\":\""); if (i) { i += 10; c = substr($0, i, 1); $0 = substr($0, 1, i - 1) (c == "0" ? "1" : "0") substr($0, i + 1) } f = 2 }
		f == 0 && $0 == "```json code-health-snapshot" { f = 1 } { print }' "$fence_first" >"$tmp/fence-snapshot.md"
	for c in block snapshot; do
		if cmp -s "$fence_first" "$tmp/fence-$c.md" || [ -z "$(fence_problems "$tmp/fence-$c.md" "$tmp/fence")" ]; then
			fail "the recipe block check didn't notice a $c changed in a copy of $fence_first"
			fence_ok=0
		fi
	done
fi
[ "$fence_ok" = 1 ] && pass "agents' recipe blocks: $fence_blocks match the sha256 on their fences, and $fence_snaps code-health-snapshot example parses with the agent's keys, schema 1 and those digests${fence_first:+; the check notices a byte changed in a block and in a snapshot digest}"

pw_ok=1
for f in agents/*.md; do
	name=${f#agents/}
	name=${name%.md}
	denied=$(frontmatter "$f" | sed -n 's/^disallowedTools:[[:space:]]*//p' | tr ', \t' '\n\n\n' | grep -E '^mcp__(playwright|plugin_playwright_playwright)__')
	[ -n "$denied" ] || continue
	printf '%s\n' "$denied" | sed -n 's/^mcp__playwright__//p' | sort -u >"$tmp/pw1"
	printf '%s\n' "$denied" | sed -n 's/^mcp__plugin_playwright_playwright__//p' | sort -u >"$tmp/pw2"
	only1=$(comm -23 "$tmp/pw1" "$tmp/pw2" | tr '\n' ' ')
	only2=$(comm -13 "$tmp/pw1" "$tmp/pw2" | tr '\n' ' ')
	[ -z "$only1" ] || { fail "$name denies under mcp__playwright__ but not mcp__plugin_playwright_playwright__: $only1"; pw_ok=0; }
	[ -z "$only2" ] || { fail "$name denies under mcp__plugin_playwright_playwright__ but not mcp__playwright__: $only2"; pw_ok=0; }
done
[ "$pw_ok" = 1 ] && pass "Playwright tool denials name each tool under both server prefixes"

grep -qF "The caller adjudicates: don't start the adjudicator." skills/orchestrate-review/SKILL.md || {
	fail "skills/orchestrate-review/SKILL.md no longer gives reviewers the sentence \"The caller adjudicates: don't start the adjudicator.\""
	brief_ok=0
}
grep -qF 'When your brief says the caller adjudicates' scripts/review-protocol.md || {
	fail "scripts/review-protocol.md no longer says what to do when the brief says the caller adjudicates"
	brief_ok=0
}
[ "$brief_ok" = 1 ] && pass "reviewers leave adjudication to orchestrate-review when its brief says so"

if grep -qF 'printf "knackpack-findings/1: critical=%d high=%d medium=%d low=%d blocking=%d\n"' scripts/review-protocol.md &&
	grep -qF '`knackpack-verdict/1: block`' scripts/review-protocol.md &&
	grep -qF '`knackpack-verdict/1: pass`' scripts/review-protocol.md; then
	pass "the review protocol defines the reply's findings and verdict lines"
else
	fail "scripts/review-protocol.md no longer defines the knackpack-findings/1: line or the knackpack-verdict/1: line; programs that read verdicts depend on both, so restore them, or name the format change as breaking in the release notes and update this check"
fi
if grep -qF 'f[++nf] = "knackpack-finding/1 " o "}"' scripts/review-protocol.md &&
	grep -qF 'every finding line the command printed, in order' scripts/review-protocol.md &&
	grep -qF 'the findings line and the last line are authoritative' scripts/review-protocol.md; then
	pass "the review protocol defines the reply's knackpack-finding/1 lines, which the findings and verdict lines outrank"
else
	fail "scripts/review-protocol.md no longer defines the knackpack-finding/1 lines, or no longer says the findings and verdict lines outrank them; programs read them, so restore them, or name the format change as breaking in the release notes and update this check"
fi

if grep -qF 'g[++ng] = o "}"' scripts/review-protocol.md &&
	grep -qF 'every coverage line the command printed, in order' scripts/review-protocol.md &&
	grep -qF 'for display, and never change the verdict' scripts/review-protocol.md; then
	pass "the review protocol defines the reply's knackpack-coverage/1 lines, which never change the verdict"
else
	fail "scripts/review-protocol.md no longer defines the knackpack-coverage/1 lines, or no longer says they never change the verdict; programs read them, so restore them, or name the format change as breaking in the release notes and update this check"
fi

if grep -qF "quote every word holding \`*\`, \`?\` or \`[\` that the shell mustn't expand, such as \`grep -r --include='*.go'\`" scripts/review-protocol.md; then
	pass "the review protocol names the glob characters to quote, with grep's --include as an example"
else
	fail "scripts/review-protocol.md no longer tells reviewers to quote words holding *, ? or [, such as grep's --include='*.go'; zsh fails on them unquoted when no file matches"
fi

prog=$(awk '/^awk -F.[|]. .$/ { p = 1; next } p && /^}. <report-dir>/ { print "}"; exit } p' scripts/review-protocol.md)
count_ok=1
count_run() {
	printf '%s\n' "$1" >"$tmp/count.md"
	got=$(awk -F'|' "$prog" "$tmp/count.md" 2>&1)
}
count_case() {
	count_run "$3"
	case $1 in
	refuse) case $got in *knackpack-finding* | *knackpack-coverage*) fail "the review protocol's count command counted $2 instead of refusing it: $got"; count_ok=0 ;; esac ;;
	*) [ "$(printf '%s\n' "$got" | tail -n 1)" = "knackpack-findings/1: $1" ] || { fail "the review protocol's count command printed '$got' for $2"; count_ok=0; } ;;
	esac
}
finding_case() {
	count_run "$3"
	[ "$got" = "$1" ] || { fail "the review protocol's count command printed '$got' for $2, not '$1'"; count_ok=0; }
	json=$(printf '%s\n' "$got" | sed -n -e 's/^knackpack-finding\/1 //p' -e 's/^knackpack-coverage\/1 //p')
	if [ -n "$json" ] && command -v jq >/dev/null 2>&1 && ! printf '%s\n' "$json" | jq -s -e 'all(type == "object")' >/dev/null 2>&1; then
		fail "a knackpack-finding/1 or knackpack-coverage/1 line the count command printed for $2 isn't a JSON object"
		count_ok=0
	fi
}
row='| ID | Severity | Blocks | Evidence | Location | Finding |
|---|---|---|---|---|---|'
count_case 'critical=0 high=1 medium=0 low=1 blocking=1' 'an Earlier column first' '## Findings table

| Earlier | ID | Severity | Blocks | Evidence | Location | Finding |
|---|---|---|---|---|---|---|
| new | F1 | High | yes | Confirmed | a.go:1 | x |
| F2 | F2 | Low | no | Confirmed | b.go:2 | y |

## Cost'
count_case refuse 'a copy of the heading in a code block' '```
## Findings table
'"$row"'
| F9 | Low | no | Confirmed | z.go:9 | sample |
```

## Findings table

'"$row"'
| F1 | High | yes | Confirmed | a.go:1 | x |'
count_case refuse 'findings as a list' '## Findings table

- F1 (High, blocks): x

## Cost'
count_case 'critical=0 high=0 medium=0 low=0 blocking=0' 'No findings. with a table of fixed findings under its own heading' '## Findings table

No findings.

### Fixed earlier findings

'"$row"'
| F2 | High | yes | Confirmed | a.go:1 | fixed |'
finding_case 'knackpack-finding/1 {"id":"F1","severity":"high","blocking":true,"path":"internal/auth/token.go","line":42,"endLine":48,"title":"Refresh token accepted after revocation | reuse","evidence":"confirmed"}
knackpack-finding/1 {"id":"F2","severity":"low","blocking":false,"title":"`opts` named \"o\" in C:\\x","evidence":"unproven"}
knackpack-findings/1: critical=0 high=1 medium=0 low=1 blocking=1' 'two findings, an escaped | and a Location of n/a' '## Findings table

'"$row"'
| F1 | **High** | yes | Confirmed | `internal/auth/token.go:42-48` | Refresh token accepted after revocation \| reuse |
| F2 | Low | no | Unproven | n/a | `opts` named "o" in C:\x |

## Cost'
finding_case 'knackpack-finding/1 {"id":"F1","severity":"medium","blocking":false,"title":"Reads outside the repository","evidence":"conditional"}
knackpack-finding/1 {"id":"F2","severity":"low","blocking":false,"path":"a/b.go","line":7,"title":"Two places"}
knackpack-findings/1: critical=0 high=0 medium=1 low=1 blocking=0' 'an Earlier column, a path with .. and a Location naming two places' '## Findings table

| Earlier | ID | Severity | Blocks | Evidence | Location | Finding |
|---|---|---|---|---|---|---|
| F3 | F1 | Medium | no | Conditional | ../lib/x.go:3 | Reads outside the repository |
| new | F2 | Low | no | Fixed? | a/b.go:7, c.go:9 | Two places |'
finding_case 'knackpack-findings/1: critical=0 high=0 medium=0 low=0 blocking=0' 'No findings.' '## Findings table

No findings.

## Cost'
rows=$(awk 'BEGIN { for (i = 1; i <= 201; i++) printf "| F%d | Low | no | Confirmed | a.go:%d | t%d |\n", i, i, i }')
want=$(awk 'BEGIN { for (i = 1; i <= 200; i++) printf "knackpack-finding/1 {\"id\":\"F%d\",\"severity\":\"low\",\"blocking\":false,\"path\":\"a.go\",\"line\":%d,\"title\":\"t%d\",\"evidence\":\"confirmed\"}\n", i, i, i; print "knackpack-findings/1: critical=0 high=0 medium=0 low=201 blocking=0" }')
finding_case "$want" '201 findings' '## Findings table

'"$row"'
'"$rows"
long=$(awk 'BEGIN { for (i = 0; i < 150; i++) printf "\303\251" }')
count_run '## Findings table

'"$row"'
| F1 | Low | no | Confirmed | a.go:1 | ab'"$long"' |'
if command -v jq >/dev/null 2>&1 && ! printf '%s\n' "$got" | sed -n 's/^knackpack-finding\/1 //p' | jq -e '.title | length >= 99 and length <= 199 and (test("�") | not)' >/dev/null 2>&1; then
	fail "the review protocol's count command didn't cut a long title to at most 199 whole characters: $got"
	count_ok=0
fi
cov='## Requirements coverage

| ID | Status | Evidence | Note |
|---|---|---|---|'
finding_case 'knackpack-coverage/1 {"id":"REQ-01","status":"verified","evidence":"internal/order/list.go:42","note":"filters by the caller'"'"'s team | ok"}
knackpack-coverage/1 {"id":"REQ-02","status":"not-verified","note":"no test reaches it"}
knackpack-coverage/1 {"id":"SEC-3","status":"violated","evidence":"api/h.go:10-12","note":"\"quoted\""}
knackpack-finding/1 {"id":"F1","severity":"high","blocking":true,"path":"api/h.go","line":10,"title":"x","evidence":"confirmed"}
knackpack-findings/1: critical=0 high=1 medium=0 low=0 blocking=1' 'three requirements and a finding' "$cov"'
| REQ-01 | Verified | `internal/order/list.go:42` | filters by the caller'"'"'s team \| ok |
| REQ-02 | Not verified | n/a | no test reaches it |
| SEC-3 | **Violated** | ./api/h.go:10-12 | "quoted" |

## Findings table

'"$row"'
| F1 | High | yes | Confirmed | api/h.go:10 | x |'
count_case refuse 'a verified requirement with no evidence' "$cov"'
| REQ-01 | Verified | n/a | trust me |

## Findings table

No findings.'
count_case refuse 'a requirement listed twice' "$cov"'
| REQ-01 | Verified | a.go:1 | |
| REQ-01 | Violated | a.go:2 | |

## Findings table

No findings.'
count_case refuse 'an ID unlike REQ-01 and a status that is not verified, violated or not verified' "$cov"'
| R1 | Verified | a.go:1 | |
| REQ-02 | Partly | a.go:2 | |

## Findings table

No findings.'
count_case refuse 'evidence outside the repository' "$cov"'
| REQ-01 | Violated | ../x.go:3 | |

## Findings table

No findings.'
count_case refuse 'a copy of the coverage heading in a code block' '```
'"$cov"'
| REQ-09 | Verified | z.go:9 | sample |
```

'"$cov"'
| REQ-01 | Verified | a.go:1 | |

## Findings table

No findings.'
count_case refuse 'a coverage heading with no table' '## Requirements coverage

All verified.

## Findings table

No findings.'
long=$(awk 'BEGIN { for (i = 0; i < 1000; i++) printf "a" }')
count_case refuse 'evidence too long for a 1,024-byte line' "$cov"'
| REQ-01 | Verified | '"$long"'.go:1 | |

## Findings table

No findings.'
rows=$(awk 'BEGIN { for (i = 1; i <= 101; i++) printf "| REQ-%d | Verified | a.go:%d | |\n", i, i }')
want=$(awk 'BEGIN { for (i = 1; i <= 100; i++) printf "knackpack-coverage/1 {\"id\":\"REQ-%d\",\"status\":\"verified\",\"evidence\":\"a.go:%d\"}\n", i, i; print "knackpack-findings/1: critical=0 high=0 medium=0 low=0 blocking=0" }')
finding_case "$want" '101 requirements' "$cov"'
'"$rows"'

## Findings table

No findings.'
note=$(awk 'BEGIN { for (i = 0; i < 250; i++) printf "\303\251" }')
path=$(awk 'BEGIN { for (i = 0; i < 900; i++) printf "b" }')
count_run "$cov"'
| REQ-01 | Verified | a.go:1 | ab'"$note"' |
| REQ-02 | Verified | '"$path"'.go:1 | ab'"$note"' |

## Findings table

No findings.'
if printf '%s\n' "$got" | LC_ALL=C awk '/^knackpack-coverage/ && length($0) > 1024 { bad = 1 } END { exit !bad }' ||
	! printf '%s\n' "$got" | grep -q '^knackpack-coverage/1 {"id":"REQ-02","status":"verified","evidence":"b*\.go:1"}$'; then
	fail "the review protocol's count command printed a coverage line past 1,024 bytes, or kept a note that took one there: $got"
	count_ok=0
fi
if command -v jq >/dev/null 2>&1 && ! printf '%s\n' "$got" | sed -n 's/^knackpack-coverage\/1 //p' | head -n 1 | jq -e '.note | length >= 100 and length <= 200 and (test("�") | not)' >/dev/null 2>&1; then
	fail "the review protocol's count command didn't cut a long note to at most 200 whole characters: $got"
	count_ok=0
fi
if [ -z "$prog" ]; then
	fail "scripts/check-agents.sh can't find the count command in scripts/review-protocol.md; update the extraction to match its first and last lines"
elif [ "$count_ok" = 1 ]; then
	pass "the review protocol's count command counts or refuses each sample report, and prints each sample's coverage and finding lines"
fi

steps=$(sed -n 's/^\*\*\([0-9][0-9]*\. [^*]*\)\*\*.*/\1/p' scripts/review-protocol.md | sed 's/\.$//')
want=$(printf '%s\n' '1. Make a scratch folder' '2. Record the starting state' '3. Find the base' '4. Read the change' \
	'5. Read the guidance yourself' "6. Decide whether you may run the change's code" '7. Experiment only in a copy' '8. Finish' \
	'9. Save the report to a file')
if [ "$steps" = "$want" ]; then
	pass "the review protocol keeps the nine numbered steps the agents cite"
else
	fail "scripts/review-protocol.md's numbered steps changed, but the agents cite them by number: update each agent that cites a moved or renamed step, then this check's list. Steps now: $(printf '%s' "$steps" | tr '\n' '|')"
fi

refs_ok=1
eval_tags=" $(sed -n 's/^tags:[[:space:]]*\[\(.*\)\][[:space:]]*$/\1/p' evals/*/prompt.md | tr ',' ' ' | tr -s ' \n' '  ') "
for ref in $(grep -rhoE --exclude-dir=results 'knackpack:[a-z0-9-]+|`[a-z0-9-]+-reviewer`' README.md docs/*.md .claude/CLAUDE.md agents skills evals | sort -u); do
	name=$(printf '%s' "$ref" | tr -d '`' | sed 's/^knackpack://')
	[ -f "agents/$name.md" ] || [ -d "skills/$name" ] && continue
	case $ref in knackpack:*) ;; *) case $eval_tags in *" $name "*) continue ;; esac ;; esac
	fail "$ref is mentioned, but no agent or skill has that name"
	refs_ok=0
done
[ "$refs_ok" = 1 ] && pass "mentions of knackpack's agents and skills name ones that exist"

spec_skill_keys='name description license compatibility metadata allowed-tools'
claude_skill_keys='when_to_use argument-hint arguments disable-model-invocation user-invocable disallowed-tools model effort context agent background hooks paths shell'
skill_keys="$spec_skill_keys $claude_skill_keys"
agent_keys='name description tools disallowedTools model maxTurns autoCompactWindow skills memory background omitClaudeMd effort isolation color experimental'
unknown_keys() {
	frontmatter "$1" | sed -n 's/^\([^[:space:]#][^:]*\):.*/\1/p' | while read -r k; do
		case " $2 " in *" $k "*) ;; *) printf '%s ' "$k" ;; esac
	done
}
keys_ok=1
for f in skills/*/SKILL.md; do
	bad=$(unknown_keys "$f" "$skill_keys")
	[ -z "$bad" ] || { fail "$f has frontmatter keys Claude Code doesn't know: $bad"; keys_ok=0; }
done
for f in agents/*.md; do
	bad=$(unknown_keys "$f" "$agent_keys")
	[ -z "$bad" ] || { fail "$f has frontmatter keys a plugin agent can't use: $bad"; keys_ok=0; }
done
if ! command -v jq >/dev/null 2>&1; then
	fail "jq isn't installed, so hooks/hooks.json wasn't checked"
	keys_ok=0
else
	bad=$(jq -r '
		(keys - ["description", "hooks"])[],
		(.hooks | keys - ["SessionStart", "Setup", "UserPromptSubmit", "UserPromptExpansion", "PreToolUse", "PermissionRequest", "PermissionDenied", "PostToolUse", "PostToolUseFailure", "PostToolBatch", "Notification", "MessageDisplay", "SubagentStart", "SubagentStop", "TaskCreated", "TaskCompleted", "Stop", "StopFailure", "TeammateIdle", "InstructionsLoaded", "ConfigChange", "CwdChanged", "DirectoryAdded", "FileChanged", "WorktreeCreate", "WorktreeRemove", "PreCompact", "PostCompact", "PreModelSwitch", "PostModelSwitch", "Elicitation", "ElicitationResult", "SessionEnd"])[],
		(.hooks[][] | keys - ["matcher", "hooks"])[],
		(.hooks[][].hooks[] | keys - ["type", "command", "args", "timeout", "if", "statusMessage", "once", "async", "asyncRewake", "shell", "onFailure"])[]
	' hooks/hooks.json 2>&1 | tr '\n' ' ')
	[ -z "$bad" ] || { fail "hooks/hooks.json has keys Claude Code doesn't know: $bad"; keys_ok=0; }
fi
[ "$keys_ok" = 1 ] && pass "frontmatter and hooks.json keys"

catalog=agents/catalog.json
cat_ok=1
cat_fail() {
	fail "$catalog: $1"
	cat_ok=0
}
catalog_drift() {
	jq -r '.agents[]?.name | strings' "$1/catalog.json" 2>/dev/null | LC_ALL=C sort >"$tmp/cat-names"
	: >"$tmp/cat-files"
	for f in "$1"/*.md; do
		[ -f "$f" ] || continue
		b=${f##*/}
		b=${b%.md}
		fm=$(frontmatter "$f" | sed -n 's/^name:[[:space:]]*//p' | sed 's/[[:space:]]*$//')
		[ "$fm" = "$b" ] || printf '%s\n' "agents/$b.md has the frontmatter name ${fm:-(none)}, not $b"
		[ -n "$fm" ] && printf '%s\n' "$fm" >>"$tmp/cat-files"
	done
	LC_ALL=C sort -o "$tmp/cat-files" "$tmp/cat-files"
	LC_ALL=C uniq -d "$tmp/cat-names" | sed 's/^/more than one entry is named /'
	LC_ALL=C comm -23 "$tmp/cat-files" "$tmp/cat-names" | sed 's/^/no entry for the agent /'
	LC_ALL=C comm -13 "$tmp/cat-files" "$tmp/cat-names" | LC_ALL=C sort -u | sed 's/$/ has an entry but no agent file/'
}
if ! command -v jq >/dev/null 2>&1; then
	fail "jq isn't installed, so $catalog wasn't checked"
	cat_ok=0
elif ! jq -e 'type == "object"' "$catalog" >/dev/null 2>&1; then
	cat_fail "missing, or not a JSON object"
else
	catalog_drift agents >"$tmp/cat-drift"
	while IFS= read -r line; do cat_fail "$line"; done <"$tmp/cat-drift"
	for f in agents/*.md; do
		a=${f#agents/}
		a=${a%.md}
		break
	done
	for c in removed renamed moved; do
		mkdir "$tmp/drift-$c" && cp agents/*.md "$catalog" "$tmp/drift-$c/" || { cat_fail "can't copy agents/ to test the drift check"; break; }
		d="$tmp/drift-$c"
		case $c in
		removed) rm "$d/$a.md" ;;
		renamed) sed "s/^name: $a\$/name: $a-renamed/" "$d/$a.md" >"$d/$a-renamed.md" && rm "$d/$a.md" ;;
		moved) mv "$d/$a.md" "$d/$a-renamed.md" ;;
		esac
		[ -n "$(catalog_drift "$tmp/drift-$c")" ] || cat_fail "the drift check didn't notice an agent file $c"
		rm -rf "$tmp/drift-$c"
	done
	jq -r '
		def strs: type == "array" and all(.[]; type == "string");
		((keys - ["format", "agents"])[] | "has the key \(.), which knackpack-catalog/1 does not define"),
		(if .format != "knackpack-catalog/1" then "format is \(.format | tojson), not \"knackpack-catalog/1\"" else empty end),
		(if (.agents | type) != "array" or (.agents | length) == 0 then "agents is not a list of entries" else empty end),
		(.agents[]? | (.name? // "with no name" | tostring) as $n | def bad(m): "the entry \($n) \(m)";
			if type != "object" then "has an entry that is not an object" else
			((keys - ["name", "kind", "summary", "appliesTo", "modes", "verdict", "findings", "canBlock", "needs"])[] | bad("has the key \(.), which knackpack-catalog/1 does not define")),
			((["name", "kind", "summary", "appliesTo", "modes", "verdict", "findings", "canBlock", "needs"] - keys)[] | bad("lacks \(.)")),
			(if (.name | type) == "string" and (.name | test("^[a-z0-9]+(-[a-z0-9]+)*$")) then empty else bad("needs a name of lowercase letters, digits and single hyphens") end),
			(if .kind == "reviewer" or .kind == "adjudicator" then empty else bad("has kind \(.kind | tojson), not reviewer or adjudicator") end),
			(if (.kind == "adjudicator") != ($n == "adjudicator") then bad("has kind \(.kind | tojson), but only the adjudicator has kind adjudicator") else empty end),
			(if (.summary | type) == "string" and (.summary | length) > 0 and (.summary | length) < 200 and (.summary | test("[\n\t`]") | not) and (.summary | endswith("."))
				then empty else bad("needs a summary of one plain-text sentence, ending with a period, under 200 characters") end),
			(if (.appliesTo | type) != "object" then bad("needs appliesTo as an object") else
				((.appliesTo | keys - ["always", "paths", "alsoWhen", "except"])[] | bad("has appliesTo.\(.), which knackpack-catalog/1 does not define")),
				(if (.appliesTo.always | type) == "boolean" then empty else bad("needs appliesTo.always as true or false") end),
				(if (.appliesTo.paths | strs) then empty else bad("needs appliesTo.paths as a list of strings") end),
				((.appliesTo.alsoWhen, .appliesTo.except) | select(. != null and (type != "string" or length == 0)) | bad("has an alsoWhen or except that is not a sentence")),
				(if .appliesTo.always == true and (.appliesTo.paths | length) > 0 then bad("is always started, so its paths must be empty") else empty end),
				(if .appliesTo.always == false and (.appliesTo.paths | length) == 0 and .appliesTo.alsoWhen == null then bad("is never chosen: it has no paths and no alsoWhen") else empty end),
				(if .appliesTo.except != null and .appliesTo.always != true then bad("has an except but is not always started") else empty end)
			end),
			(if (.modes | strs) and all(.modes[]; test("^[a-z]+(-[a-z]+)*$")) then empty else bad("needs modes as a list of lowercase names") end),
			(if .verdict == "knackpack-verdict/1" then empty else bad("has verdict \(.verdict | tojson), not \"knackpack-verdict/1\"") end),
			(if .kind == "adjudicator" and .findings != [] then bad("is the adjudicator, which has no findings lines, so its findings must be []")
				elif .kind == "reviewer" and .findings != ["knackpack-findings/1", "knackpack-finding/1"] then bad("needs findings [\"knackpack-findings/1\", \"knackpack-finding/1\"]")
				else empty end),
			(if (.canBlock | type) == "boolean" then empty else bad("needs canBlock as true or false") end),
			(if (.needs | type) != "object" then bad("needs needs as an object") else
				((.needs | keys - ["network", "browser", "runsCode"])[] | bad("has needs.\(.), which knackpack-catalog/1 does not define")),
				(if (.needs.network | type) == "boolean" and (.needs.browser | type) == "boolean" then empty else bad("needs needs.network and needs.browser as true or false") end),
				(if .needs.runsCode == "never" or .needs.runsCode == "trusted-only" or .needs.runsCode == "disposable-only" then empty
					else bad("has needs.runsCode \(.needs.runsCode | tojson), not never, trusted-only or disposable-only") end)
			end)
			end)
	' "$catalog" >"$tmp/cat-schema" 2>&1
	while IFS= read -r line; do cat_fail "$line"; done <"$tmp/cat-schema"
	jq -r '.agents[]? | "\(.name) \(.needs.network) \(.needs.browser)"' "$catalog" >"$tmp/cat-needs" 2>/dev/null
	for f in agents/*.md; do
		name=${f#agents/}
		name=${name%.md}
		tools=$(frontmatter "$f" | sed -n 's/^tools:[[:space:]]*//p')
		net=false browser=false
		tool_is 'WebFetch|WebSearch' && net=true
		tool_is 'mcp__(playwright|plugin_playwright_playwright)__.*' && browser=true
		line=$(grep "^$name " "$tmp/cat-needs")
		[ -z "$line" ] || [ "$line" = "$name $net $browser" ] ||
			cat_fail "the entry $name says network and browser are ${line#"$name "}, but its tools give $net $browser"
	done
fi
[ "$cat_ok" = 1 ] && pass "$catalog: an entry for each of the $n agent files, in knackpack-catalog/1's fields; the drift check notices an agent file removed or renamed"

pat_ok=1
pat_fail() {
	fail "$catalog paths: $1"
	pat_ok=0
}
cat >"$tmp/cat-want" <<'EOF'
go.mod	go-code-reviewer
cmd/x/main.go	go-code-reviewer
pyproject.toml	python-code-reviewer
setup.py	python-code-reviewer
requirements.txt	python-code-reviewer
requirements-dev.txt	python-code-reviewer
app/main.py	python-code-reviewer
Dockerfile	docker-reviewer
deploy/Dockerfile	docker-reviewer
Containerfile	docker-reviewer
build/api.Dockerfile	docker-reviewer
docker-bake.hcl	docker-reviewer
compose.yaml	docker-reviewer
compose.override.yml	docker-reviewer
docker-compose.yml	docker-reviewer
docker-compose.prod.yml	docker-reviewer
charts/web/Chart.yaml	kubernetes-reviewer
k8s/overlays/prod/kustomization.yaml	kubernetes-reviewer
src/Button.jsx	react-code-reviewer ui-code-reviewer
app/page.tsx	react-code-reviewer typescript-code-reviewer ui-code-reviewer
infra/main.tf	terraform-reviewer
infra/main.tofu	terraform-reviewer
env/prod.tfvars	terraform-reviewer
tests/main.tftest.hcl	terraform-reviewer
live/prod/terragrunt.hcl	terraform-reviewer
db/migrations/0001_init.sql	database-reviewer
db/migrations/20240101_add_users.rb	database-reviewer
migrate/000002_orders.up.go	database-reviewer go-code-reviewer
alembic/versions/a1b2_add_index.py	database-reviewer python-code-reviewer
sql/report.sql	database-reviewer
prisma/schema.prisma	database-reviewer
db/schema.rb	database-reviewer
public/index.html	ui-code-reviewer
legacy/page.htm	ui-code-reviewer
templates/page.tmpl	ui-code-reviewer
templates/page.jinja	ui-code-reviewer
app/views/home.html.erb	ui-code-reviewer
src/App.vue	ui-code-reviewer
src/App.svelte	ui-code-reviewer
styles/site.css	css-code-reviewer ui-code-reviewer
styles/site.scss	css-code-reviewer
styles/site.sass	css-code-reviewer
styles/theme.less	css-code-reviewer
src/util.ts	typescript-code-reviewer
types/index.d.ts	typescript-code-reviewer
src/esm.mts	typescript-code-reviewer
src/cjs.cts	typescript-code-reviewer
tsconfig.json	typescript-code-reviewer
packages/a/tsconfig.build.json	typescript-code-reviewer
README.md
docs/guide.md
package.json
go.sum
src/index.js
config/app.yaml
notes/Dockerfile.md
scripts/migrate.sh
src/ts/index.js
EOF
tab=$(printf '\t')
cut -f 1 "$tmp/cat-want" >"$tmp/cat-samples"
if command -v jq >/dev/null 2>&1 && jq -r '.agents[] | .name as $n | .appliesTo.paths[] | "\($n)\t\(.)"' "$catalog" >"$tmp/cat-pats" 2>/dev/null; then
	if command -v go >/dev/null 2>&1; then
		how='Go regexp'
		by="Go's regexp"
		mkdir "$tmp/catgo"
		printf 'module catalogcheck\n\ngo 1.18\n' >"$tmp/catgo/go.mod"
		cat >"$tmp/catgo/main.go" <<'EOF'
// Reads "<agent>\t<pattern>" lines from the first file and paths from the
// second. Prints "bad\t<agent>\t<pattern>\t<error>" for a pattern Go's regexp
// rejects, "unused\t<agent>\t<pattern>" for one no path matches, and
// "path\t<path>\t<agents>" with the agents whose patterns match each path.
package main

import (
	"bufio"
	"fmt"
	"os"
	"regexp"
	"strings"
)

func lines(name string) []string {
	f, err := os.Open(name)
	if err != nil {
		fmt.Println("bad\t\t\t" + err.Error())
		os.Exit(1)
	}
	defer f.Close()
	var out []string
	s := bufio.NewScanner(f)
	for s.Scan() {
		out = append(out, s.Text())
	}
	return out
}

func main() {
	type rule struct {
		agent, pattern string
		re             *regexp.Regexp
		used           bool
	}
	var rules []*rule
	for _, l := range lines(os.Args[1]) {
		agent, pattern, _ := strings.Cut(l, "\t")
		re, err := regexp.Compile(pattern)
		if err != nil {
			fmt.Printf("bad\t%s\t%s\t%v\n", agent, pattern, err)
			continue
		}
		rules = append(rules, &rule{agent: agent, pattern: pattern, re: re})
	}
	for _, p := range lines(os.Args[2]) {
		var hit []string
		for _, r := range rules {
			if r.re.MatchString(p) {
				r.used = true
				if len(hit) == 0 || hit[len(hit)-1] != r.agent {
					hit = append(hit, r.agent)
				}
			}
		}
		fmt.Printf("path\t%s\t%s\n", p, strings.Join(hit, " "))
	}
	for _, r := range rules {
		if !r.used {
			fmt.Printf("unused\t%s\t%s\n", r.agent, r.pattern)
		}
	}
}
EOF
		(cd "$tmp/catgo" && env GOFLAGS= GOWORK=off GOTOOLCHAIN=local go run . "$tmp/cat-pats" "$tmp/cat-samples") >"$tmp/cat-got" 2>"$tmp/cat-goerr" ||
			{ [ -s "$tmp/cat-goerr" ] && pat_fail "the Go check didn't run: $(head -c 300 "$tmp/cat-goerr")"; }
	else
		how='grep -E, without Go: lookaround and backreferences rejected, not compiled as RE2'
		by='the check without Go'
		grep -E '\(\?<?[=!]|\\[1-9]' "$tmp/cat-pats" | while IFS="$tab" read -r a p; do
			printf 'bad\t%s\t%s\tlookaround or a backreference, which RE2 lacks\n' "$a" "$p"
		done >"$tmp/cat-got"
		while IFS="$tab" read -r a p; do
			grep -E -- "$p" "$tmp/cat-samples" >"$tmp/cat-hit" 2>"$tmp/cat-err"
			[ $? -le 1 ] && [ ! -s "$tmp/cat-err" ] || { printf 'bad\t%s\t%s\tgrep -E rejects it\n' "$a" "$p"; continue; }
			[ -s "$tmp/cat-hit" ] || printf 'unused\t%s\t%s\n' "$a" "$p"
			sed "s/\$/$tab$a/" "$tmp/cat-hit" >>"$tmp/cat-pairs"
		done <"$tmp/cat-pats" >>"$tmp/cat-got"
		while IFS= read -r p; do
			printf 'path\t%s\t%s\n' "$p" "$(awk -F '\t' -v p="$p" '$1 == p { print $2 }' "$tmp/cat-pairs" 2>/dev/null | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//')"
		done <"$tmp/cat-samples" >>"$tmp/cat-got"
	fi
	while IFS="$tab" read -r kind a b c; do
		case $kind in
		bad) pat_fail "the entry $a has a pattern $by rejects: $b ($c)" ;;
		unused) pat_fail "no sample path matches the entry $a's pattern $b; add a sample for the file type it stands for" ;;
		path)
			got=$(printf '%s\n' "$b" | tr ' ' '\n' | sed '/^$/d' | LC_ALL=C sort | tr '\n' ' ' | sed 's/^ *//; s/ $//')
			want=$(awk -F '\t' -v p="$a" '$1 == p { print $2 }' "$tmp/cat-want" | tr ' ' '\n' | sed '/^$/d' | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')
			[ "$got" = "$want" ] || pat_fail "$a selects ${got:-no path-based reviewer}, but Orchestrate review chooses ${want:-none} for it"
			;;
		esac
	done <"$tmp/cat-got"
	[ "$(grep -c "^path$tab" "$tmp/cat-got")" = "$(wc -l <"$tmp/cat-samples" | tr -d ' ')" ] || pat_fail "the check with $how didn't report every sample path"
	[ "$pat_ok" = 1 ] && pass "$catalog paths: $(wc -l <"$tmp/cat-pats" | tr -d ' ') patterns compile and select the reviewers Orchestrate review names for $(wc -l <"$tmp/cat-samples" | tr -d ' ') sample paths ($how)"
else
	fail "$catalog paths weren't checked: jq isn't installed or can't read the catalog"
fi

case_keys='schema_version name description tags plugins runs expected_outcome model max_turns timeout_seconds allowed_tools append_system_prompt env'
yaml_keys='schema_version name description tags plugins runs expected_outcome context scaffold_script history_file add_dirs execution prompt model max_turns timeout_seconds allowed_tools append_system_prompt env graders'
grader_keys='type weight arm pattern flags match target tool input_match min max before after path exists criteria focus baseline_file'
grader_types='regex tool_used tool_order file_exists llm baseline'
unquote() {
	sed -e '/^"/{' -e 's/^\("[^"]*"\).*/\1/' -e 's/^"//' -e 's/"$//' -e b -e '}' \
		-e "/^'/{" -e "s/^\\('.*'\\)[^']*\$/\\1/" -e "s/^'//" -e "s/'\$//" -e "s/''/'/g" -e b -e '}' \
		-e 's/[[:space:]]#.*$//' -e 's/[[:space:]]*$//'
}
value() { sed -n "s/^[[:space:]]*$1:[[:space:]]*//p" | unquote; }
colon_values() {
	frontmatter "$1" | awk '/^[A-Za-z_][A-Za-z0-9_]*:[[:space:]]/ {
		v = $0; sub(/^[^:]*:[[:space:]]*/, "", v)
		if (v !~ /^["\047[{|>]/ && v ~ /: |:$/) { k = $0; sub(/:.*/, "", k); printf "%s ", k }
	}'
}
unknown_yaml_keys() {
	awk '
		function indent(s) { match(s, /^ */); return RLENGTH }
		inblock && (NF == 0 || indent($0) > bi) { next }
		{ inblock = 0 }
		/^ *(- +)?[A-Za-z_][A-Za-z0-9_]*:/ {
			k = $0; sub(/^ *(- +)?/, "", k); sub(/:.*/, "", k); print k
			if ($0 ~ /: *[|>][-+0-9]* *(#.*)?$/) { inblock = 1; bi = indent($0) }
		}' "$1" | while read -r k; do
		case $k in EVAL_*) continue ;; esac
		case " $2 " in *" $k "*) ;; *) printf '%s ' "$k" ;; esac
	done
}
have_bash=; command -v bash >/dev/null 2>&1 && have_bash=1
have_node=; command -v node >/dev/null 2>&1 && have_node=1
evals_ok=1
for d in evals/*/; do
	c=${d%/}
	[ "$c" = evals/results ] && continue
	[ -f "$c/prompt.md" ] || [ -f "$c/case.yaml" ] || { fail "$c has neither prompt.md nor case.yaml"; evals_ok=0; continue; }
	if [ -f "$c/prompt.md" ]; then
		bad=$(unknown_keys "$c/prompt.md" "$case_keys")
		[ -z "$bad" ] || { fail "$c/prompt.md has frontmatter keys claude plugin eval doesn't know: $bad"; evals_ok=0; }
		bad=$(colon_values "$c/prompt.md")
		[ -z "$bad" ] || { fail "$c/prompt.md has unquoted values holding \": \" or ending in \":\", which YAML can't parse: $bad"; evals_ok=0; }
		[ -n "$(body "$c/prompt.md" | tr -d '[:space:]')" ] || grep -q '^[[:space:]]*prompt:' "$c/case.yaml" 2>/dev/null || { fail "$c has no prompt"; evals_ok=0; }
	else
		grep -q '^[[:space:]]*prompt:' "$c/case.yaml" || { fail "$c has no prompt"; evals_ok=0; }
	fi
	if [ -f "$c/case.yaml" ]; then
		bad=$(unknown_yaml_keys "$c/case.yaml" "$yaml_keys $grader_keys")
		[ -z "$bad" ] || { fail "$c/case.yaml has keys claude plugin eval doesn't know: $bad"; evals_ok=0; }
		fixture=$(value scaffold_script <"$c/case.yaml")
		if [ -n "$fixture" ]; then
			if [ ! -f "$c/$fixture" ]; then fail "$c/case.yaml names a fixture that doesn't exist: $fixture"; evals_ok=0
			elif [ -n "$have_bash" ] && ! bash -n "$c/$fixture" 2>"$tmp/err"; then fail "$c/$fixture doesn't parse: $(head -c 200 "$tmp/err")"; evals_ok=0
			fi
		fi
	fi
	if [ -z "$(ls "$c"/graders/*.md 2>/dev/null)" ] && ! grep -q '^graders:' "$c/case.yaml" 2>/dev/null; then fail "$c has no graders"; evals_ok=0; fi
	for g in "$c"/graders/*.md; do
		[ -f "$g" ] || continue
		t=$(frontmatter "$g" | value type)
		case " $grader_types " in *" $t "*) ;; *) fail "$g has type '$t', not one of: $grader_types"; evals_ok=0 ;; esac
		case $t in
		regex) need=pattern ;; tool_used) need=tool ;; tool_order) need="before after" ;; file_exists) need=path ;; baseline) need=baseline_file ;; *) need= ;;
		esac
		for k in $need; do
			[ -n "$(frontmatter "$g" | value "$k")" ] || { fail "$g is a $t grader without $k"; evals_ok=0; }
		done
		if [ "$t" = llm ] && [ -z "$(frontmatter "$g" | value criteria)" ] && [ -z "$(body "$g" | tr -d '[:space:]')" ]; then
			fail "$g is an llm grader with no criteria and an empty body"; evals_ok=0
		fi
		bad=$(unknown_keys "$g" "$grader_keys")
		[ -z "$bad" ] || { fail "$g has keys claude plugin eval doesn't know: $bad"; evals_ok=0; }
		bad=$(colon_values "$g")
		[ -z "$bad" ] || { fail "$g has unquoted values holding \": \" or ending in \":\", which YAML can't parse: $bad"; evals_ok=0; }
		a=$(frontmatter "$g" | value arm)
		case $a in ''|with-only|both) ;; *) fail "$g has arm '$a', not with-only or both"; evals_ok=0 ;; esac
		for k in target focus; do
			v=$(frontmatter "$g" | value "$k")
			case $v in ''|last_message|trace|files|mock_calls|'{'*source:*file*,*path:*'}') ;; *) fail "$g has $k '$v', which isn't a documented value"; evals_ok=0 ;; esac
		done
		if [ -n "$have_node" ]; then
			for k in pattern input_match; do
				v=$(frontmatter "$g" | value "$k")
				[ -z "$v" ] || P="$v" node -e 'new RegExp(process.env.P)' 2>/dev/null || { fail "$g's $k isn't a valid JavaScript regex: $v"; evals_ok=0; }
			done
		fi
	done
done
note=
[ -n "$have_bash" ] || note="$note, fixtures not parsed: no bash"
[ -n "$have_node" ] || note="$note, regexes not compiled: no node"
ncases=$(find evals -mindepth 1 -maxdepth 1 -type d ! -name results ! -name '.*' | wc -l | tr -d ' ')
[ "$evals_ok" = 1 ] && pass "eval cases: $ncases complete$note"

standard_names=' .env.example .golangci.yml conftest.py email.py glossary.md kustomization.yaml REVIEW.md SECURITY.md '
for f in evals/*/fixture.sh; do
	grep -o -E '(cat|tee)[[:space:]]+>?[[:space:]]*["'\'']?[A-Za-z0-9_./-]+' "$f" |
		sed 's/^...[[:space:]]*>*[[:space:]]*//; s/^["'\'']//; s#.*/##' | grep '\.' | sort -u
done | sort | uniq -c | awk '$1 == 1 { print $2 }' >"$tmp/fixture-names"
leaks=
while read -r n; do
	case $standard_names in *" $n "*) continue ;; esac
	re="(^|[^A-Za-z0-9_.-])$(printf '%s' "$n" | sed 's/[.]/\\./g')([^A-Za-z0-9_-]|\$)"
	hits=$(grep -l -E -- "$re" agents/*.md skills/*/SKILL.md 2>/dev/null | tr '\n' ' ')
	[ -z "$hits" ] || leaks="$leaks $n (${hits% })"
done <"$tmp/fixture-names"
if [ -n "$leaks" ]; then
	fail "agents or skills name a file that one eval fixture writes, which teaches them that case; use another example, or add a standard name to the list in this check:$leaks"
else
	pass "no eval fixture's file names in agents or skills"
fi

trig_ok=1
gaps=evals/trigger-gaps.txt
for f in skills/*/SKILL.md; do
	[ "$(frontmatter "$f" | value disable-model-invocation)" = true ] && continue
	n=${f#skills/}
	printf 'Skill knackpack:%s\n' "${n%/SKILL.md}"
done >"$tmp/trig-comps"
for f in agents/*.md; do n=${f#agents/}; printf 'Agent knackpack:%s\n' "${n%.md}"; done >>"$tmp/trig-comps"
awk '
	function uq(v, q) {
		q = substr(v, 1, 1)
		if (q == "\047" || q == "\"") { v = substr(v, 2); sub(q "[[:space:]]*(#.*)?$", "", v); if (q == "\047") gsub("\047\047", "\047", v); return v }
		sub(/[[:space:]]+#.*$/, "", v); sub(/[[:space:]]+$/, "", v); return v
	}
	function flush(c, k, q) {
		if (file == "") return
		c = file; sub(/^evals\//, "", c); sub(/\/.*/, "", c)
		if (t == "tool_order") {
			tool = b; sub(/.*tool:[[:space:]]*/, "", tool); sub(/[^A-Za-z].*/, "", tool)
			im = ""
			if (b ~ /input_match:/) {
				im = b; sub(/.*input_match:[[:space:]]*/, "", im); q = substr(im, 1, 1)
				if (q == "\047" || q == "\"") { im = substr(im, 2); sub(q ".*", "", im) } else sub(/[[:space:]]*[,}].*/, "", im)
			}
			k = "starts"
		} else if (t == "tool_used") {
			if (mx == "0") k = "quiet"; else if (mn == "0") return; else k = "starts"
		} else return
		printf "%s\t%s\t%s\t%s\n", c, k, tool, im
	}
	FNR == 1 { flush(); file = FILENAME; n = 0; t = tool = im = mn = mx = b = "" }
	/^---[[:space:]]*$/ { n++; next }
	n == 1 && match($0, /^[A-Za-z_]+:/) {
		k = substr($0, 1, RLENGTH - 1); v = substr($0, RLENGTH + 1); sub(/^[[:space:]]+/, "", v)
		if (k == "type") t = uq(v); else if (k == "tool") tool = uq(v); else if (k == "input_match") im = uq(v)
		else if (k == "min") mn = uq(v); else if (k == "max") mx = uq(v); else if (k == "before") b = v
	}
	END { flush() }' evals/*/graders/*.md >"$tmp/trig-graders"
awk -F '\t' '
	NR == FNR { split($0, a, " "); tool[++n] = a[1]; comp[n] = a[2]; next }
	{ for (i = 1; i <= n; i++) {
		if (tool[i] != $3) continue
		s = comp[i]; sub(/^knackpack:/, "", s)
		if ($4 ~ ("(^|[^a-z0-9-])" s "([^a-z0-9-]|$)")) print $1, $2, comp[i], "named"
		else if ($2 == "quiet" && $3 == "Agent" && ($4 == "" || $4 == "knackpack:")) print $1, $2, comp[i], "any"
	} }' "$tmp/trig-comps" "$tmp/trig-graders" | sort -u >"$tmp/trig-claims"
awk '
	FNR == 1 { n = 0; c = FILENAME; sub(/^evals\//, "", c); sub(/\/.*/, "", c) }
	/^---[[:space:]]*$/ { n++; next }
	n == 1 && /^tags:[[:space:]]*\[.*\][[:space:]]*$/ {
		v = $0; sub(/^tags:[[:space:]]*\[/, "", v); sub(/\][[:space:]]*$/, "", v); gsub(/[[:space:]"\047]/, "", v)
		m = split(v, a, ",")
		for (i = 1; i <= m; i++) if (a[i] ~ /^(starts|quiet):/) { k = a[i]; sub(/:.*/, "", k); x = a[i]; sub(/^[a-z]*:/, "", x); print c, k, x }
	}' evals/*/prompt.md | sort -u >"$tmp/trig-tags"
bad=$(awk 'NR == FNR { ok[$2] = 1; next } !($3 in ok) { printf "%s (%s:%s) ", $1, $2, $3 }' "$tmp/trig-comps" "$tmp/trig-tags")
[ -z "$bad" ] || { fail "eval cases tag a component that isn't a skill or agent Claude starts on its own: ${bad% }"; trig_ok=0; }
cut -d ' ' -f 1-3 "$tmp/trig-claims" | sort -u >"$tmp/trig-backed"
bad=$(comm -23 "$tmp/trig-tags" "$tmp/trig-backed" | awk '{ printf "%s (%s:%s) ", $1, $2, $3 }')
[ -z "$bad" ] || { fail "eval cases carry a starts: or quiet: tag that no grader checks, so the case can't fail on it: ${bad% }"; trig_ok=0; }
bad=$(awk '$4 == "named" { print $1, $2, $3 }' "$tmp/trig-claims" | sort -u | comm -23 - "$tmp/trig-tags" | awk '{ printf "%s (\"%s:%s\") ", $1, $2, $3 }')
[ -z "$bad" ] || { fail "eval cases have a grader that checks a skill or agent starts or stays quiet, without the tag that says so; add it to the case's tags: ${bad% }"; trig_ok=0; }
bad=$(awk '{ k[$1 " " $3] = k[$1 " " $3] $2 } END { for (x in k) if (k[x] ~ /starts/ && k[x] ~ /quiet/) printf "%s ", x }' "$tmp/trig-tags")
[ -z "$bad" ] || { fail "eval cases tag one component both starts: and quiet:, which contradict each other: ${bad% }"; trig_ok=0; }
if [ ! -f "$gaps" ]; then
	fail "$gaps is missing"
	trig_ok=0
else
	sed -e 's/#.*//' -e 's/[[:space:]]//g' "$gaps" | grep -v '^$' | sort -u >"$tmp/trig-gaps"
	missing='' listed='' stale='' unknown=''
	while read -r _ comp; do
		s=$(grep -c " starts $comp\$" "$tmp/trig-tags")
		q=$(grep -c " quiet $comp\$" "$tmp/trig-tags")
		if [ "$s" = 0 ] || [ "$q" = 0 ]; then
			grep -qxF "$comp" "$tmp/trig-gaps" && { listed="$listed $comp"; continue; }
			why=
			[ "$s" != 0 ] || why="no starts: case"
			[ "$q" != 0 ] || why="${why:+$why, }no quiet: case"
			missing="$missing $comp ($why)"
		elif grep -qxF "$comp" "$tmp/trig-gaps"; then
			stale="$stale $comp"
		fi
	done <"$tmp/trig-comps"
	while read -r comp; do awk -v c="$comp" '$2 == c { f = 1 } END { exit !f }' "$tmp/trig-comps" || unknown="$unknown $comp"; done <"$tmp/trig-gaps"
	[ -z "$missing" ] || { fail "skills or agents Claude starts on its own lack a case for when they should start or for when they shouldn't, and $gaps doesn't list them; add the cases, tagged starts: and quiet:, rather than listing them:$missing"; trig_ok=0; }
	[ -z "$stale" ] || { fail "$gaps lists skills or agents that now have a starts: and a quiet: case; remove them, since the list may only shrink:$stale"; trig_ok=0; }
	[ -z "$unknown" ] || { fail "$gaps lists names that aren't a skill or agent Claude starts on its own:$unknown"; trig_ok=0; }
fi
if [ "$trig_ok" = 1 ]; then
	ncomp=$(wc -l <"$tmp/trig-comps" | tr -d ' ')
	ngap=$(printf '%s' "$listed" | wc -w | tr -d ' ')
	pass "trigger coverage: $((ncomp - ngap)) of $ncomp skills and agents Claude starts on its own have a starts: and a quiet: case; $gaps lists the other $ngap"
fi

spec_ok=1
for f in skills/*/SKILL.md; do
	bad=$(frontmatter "$f" | awk '
		/^[[:space:]]*$/ { next }
		!/^[a-z][a-z0-9-]*: [^[:space:]]/ { printf "line \"%s\" isn'\''t one `key: value`; ", $0; next }
		{
			k = $0; sub(/:.*/, "", k); v = $0; sub(/^[^:]*: /, "", v)
			if (seen[k]++) printf "%s appears twice; ", k
			else if (v ~ /^"/) { if (v !~ /^"[^"\\]*"$/) printf "%s has an escape, an inner \" or no closing quote; ", k }
			else if (v ~ /^\047/) { if (v !~ /^\047([^\047]|\047\047)*\047$/) printf "%s has no closing quote; ", k }
			else if (v ~ /^[][{}>|*&!%@#`?:,-]/ || v ~ /: |:$| #/) printf "%s needs quotes, as YAML would read it differently; ", k
		}')
	[ -z "$bad" ] || { fail "$f frontmatter: ${bad%; }"; spec_ok=0; }
	dir=$(basename "$(dirname "$f")")
	name=$(frontmatter "$f" | value name | head -n 1)
	if [ -z "$name" ]; then
		fail "$f has no name, which the Agent Skills format requires"; spec_ok=0
	elif ! printf '%s\n' "$name" | grep -Eqx '[a-z0-9]+(-[a-z0-9]+)*' || [ "$(printf '%s' "$name" | chars)" -gt 64 ]; then
		fail "$f's name \"$name\" must be 1 to 64 lowercase letters, digits and single hyphens between them"; spec_ok=0
	elif [ "$name" != "$dir" ]; then
		fail "$f's name \"$name\" must match its folder, $dir"; spec_ok=0
	fi
	n=$(frontmatter "$f" | value description | head -n 1 | tr -d '\n' | chars)
	[ "$n" -ge 1 ] && [ "$n" -le 1024 ] || { fail "$f's description is $n characters; the Agent Skills format allows 1 to 1,024"; spec_ok=0; }
	if frontmatter "$f" | grep -q '^compatibility:'; then
		n=$(frontmatter "$f" | value compatibility | head -n 1 | tr -d '\n' | chars)
		[ "$n" -ge 1 ] && [ "$n" -le 500 ] || { fail "$f's compatibility is $n characters; the Agent Skills format allows 1 to 500"; spec_ok=0; }
	fi
done
[ "$spec_ok" = 1 ] && pass "Agent Skills format: names, descriptions and one-line frontmatter"

for f in skills/*/SKILL.md; do
	c=$(chars <"$f")
	[ "$c" -lt 19000 ] || fail "$f is $c characters, over 19,000"
done
c=$(body skills/track-intent/SKILL.md | chars)
if [ "$c" -lt 8500 ]; then pass "skill sizes (track-intent body $c characters)"; else fail "track-intent's body is $c characters, over 8,500"; fi

listed_limit=51000
listed=0
for f in skills/*/SKILL.md agents/*.md; do
	frontmatter "$f" | grep -Eq '^disable-model-invocation:[[:space:]]*true[[:space:]]*$' && continue
	listed=$((listed + $(frontmatter "$f" | value description | head -n 1 | tr -d '\n' | chars)))
done
if [ "$listed" -le "$listed_limit" ]; then
	pass "descriptions every session loads: $listed characters, limit $listed_limit"
else
	fail "the descriptions every session loads are $listed characters, over $listed_limit; shorten one, or raise the limit here and in docs/cost-and-models.md"
fi

palette=$(sed -n '/^```css$/,/^```$/p' skills/visualize/SKILL.md | sed -n '/^:root {$/,/^}$/p')
measured=$(printf '%s\n' "$palette" | LC_ALL=C awk '
	function hexval(h, i) { return (index("0123456789abcdef", substr(h, i, 1)) - 1) * 16 + index("0123456789abcdef", substr(h, i + 1, 1)) - 1 }
	function lum(h,   i, c, s) {
		s = 0
		for (i = 0; i < 3; i++) {
			c = hexval(h, 2 * i + 1) / 255
			c = c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ^ 2.4
			s += (i == 0 ? 0.2126 : i == 1 ? 0.7152 : 0.0722) * c
		}
		return s
	}
	function ratio(a, b,   x, y) { x = lum(a) + 0.05; y = lum(b) + 0.05; return x > y ? x / y : y / x }
	{
		n = split($0, decl, ";")
		for (i = 1; i <= n; i++) {
			d = decl[i]
			gsub(/[ \t]/, "", d)
			if (d !~ /^--[a-z-]+:#/) continue
			name = substr(d, 3, index(d, ":") - 3)
			hex = tolower(substr(d, index(d, "#") + 1))
			if (hex !~ /^[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]$/) { printf "--%s is #%s, not six hex digits; ", name, hex; continue }
			if (name == "page" || name == "card" || name ~ /-bg$/) bg[name] = hex
			else if (name == "line") line = hex
			else text[name] = hex
		}
	}
	END {
		n = split("ink muted observed inferred proposed unknown risk ok added removed changed", want, " ")
		for (i = 1; i <= n; i++) if (!(want[i] in text)) printf "--%s is missing; ", want[i]
		if (!("page" in bg) || !("card" in bg)) printf "--page or --card is missing; "
		if (line == "") printf "--line is missing; "
		low = 99; lline = 99; nt = 0; nb = 0
		for (b in bg) {
			nb++
			for (t in text) {
				r = ratio(text[t], bg[b])
				if (r < 4.5) printf "--%s on --%s is %.2f:1, under 4.5:1; ", t, b, r
				if (r < low) { low = r; pair = "--" t " on --" b }
			}
			if (line != "") {
				r = ratio(line, bg[b])
				if (r < 3) printf "--line on --%s is %.2f:1, under 3:1; ", b, r
				if (r < lline) lline = r
			}
		}
		for (t in text) nt++
		printf "\n%d %d %.2f %.2f %s\n", nt, nb, low, lline, pair
	}')
bad=$(printf '%s\n' "$measured" | sed '$d' | tr -d '\n')
if [ -z "$palette" ]; then
	fail "skills/visualize/SKILL.md has no :root palette in a css block for scripts/check-agents.sh to measure"
elif [ -n "$bad" ]; then
	fail "skills/visualize/SKILL.md's palette misses WCAG contrast: ${bad%; }"
else
	read -r texts backgrounds text_low line_low text_low_pair <<EOF
$(printf '%s\n' "$measured" | tail -n 1)
EOF
	pass "visualize palette: $texts text colours at least 4.5:1 on $backgrounds backgrounds (lowest $text_low:1, $text_low_pair), --line at least $line_low:1"
fi

finish
