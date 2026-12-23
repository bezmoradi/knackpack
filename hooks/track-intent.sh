#!/bin/sh

umask 077
trap 'exit 0' EXIT
mode=${1:-}
case $mode in rules | state | prompt | tool | stop | manual) ;; *) exit 0 ;; esac

here=$(CDPATH='' cd -- "$(dirname -- "$0")" 2>/dev/null && pwd -P) || exit 0
plugin_root=${here%/*}
skill=$plugin_root/skills/track-intent/SKILL.md

owned_by_me() { [ -n "$(find -H "$1" -prune -user "$(id -u)" 2>/dev/null)" ]; }

field() {
	printf '%s\n' "$input" | awk -v k="$1" '
	match($0, "\"" k "\"[ \t]*:[ \t]*\"[^\"]*\"") {
		s = substr($0, RSTART, RLENGTH)
		sub(/^"[^"]*"[ \t]*:[ \t]*"/, "", s)
		print substr(s, 1, length(s) - 1)
		exit
	}'
}

turn_check() {
	printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && return 0
	tp=$(field transcript_path)
	case $tp in /*.jsonl) ;; *) return 0 ;; esac
	[ -f "$tp" ] && [ ! -L "$tp" ] && [ -r "$tp" ] || return 0
	docs=${XDG_STATE_HOME:-}
	case $docs in /*) ;; *) docs=${HOME:-}/.local/state ;; esac
	docs=${docs%"${docs##*[!/]}"}/knackpack/intent/
	cut=0
	size=$(wc -c <"$tp" 2>/dev/null | tr -d ' ')
	case $size in '' | *[!0-9]*) return 0 ;; esac
	[ "$size" -le 4000000 ] || cut=1
	list=$(tail -c 4000000 "$tp" 2>/dev/null | LC_ALL=C awk -v cut="$cut" -v docs="$docs" '
	function reset() { k = 0; split("", I); split("", P); split("", F) }
	function dec(s,   o, i, c) {
		o = ""
		while ((i = index(s, "\\")) > 0) {
			o = o substr(s, 1, i - 1)
			c = substr(s, i + 1, 1)
			if (c == "u") { o = o "?"; s = substr(s, i + 6) }
			else { o = o (c == "\"" || c == "\\" || c == "/" ? c : "?"); s = substr(s, i + 2) }
		}
		return o s
	}
	NR == 1 && cut { next }
	index($0, "{\"type\":\"api-request") == 1 || index($0, "\"isSidechain\":true") { next }
	index($0, "\"type\":\"user\"") {
		if (index($0, "\"type\":\"tool_result\"")) {
			if (!index($0, "\"is_error\":true")) next
			s = $0
			c = 0
			while (match(s, /"tool_use_id":"[^"]*"/)) {
				id = substr(s, RSTART + 15, RLENGTH - 16)
				c++
				s = substr(s, RSTART + RLENGTH)
			}
			if (c == 1) for (j = 1; j <= k; j++) if (I[j] == id) F[j] = 1
			next
		}
		if (index($0, "\"isCompactSummary\":true")) next
		if (index($0, "\"isMeta\":true") && !index($0, "\"origin\":{\"kind\":\"peer\"")) next
		reset()
		ran = 0
		next
	}
	index($0, "\"type\":\"assistant\"") && index($0, "\"type\":\"tool_use\"") {
		s = $0
		while (match(s, /"type":"tool_use","id":"[^"]*","name":"[^"]*","input":[{]/)) {
			m = substr(s, RSTART, RLENGTH)
			s = substr(s, RSTART + RLENGTH)
			match(m, /"id":"[^"]*"/)
			id = substr(m, RSTART + 6, RLENGTH - 7)
			match(m, /"name":"[^"]*"/)
			name = substr(m, RSTART + 8, RLENGTH - 9)
			if (name == "Bash" || name == "PowerShell") { reset(); ran = 1; continue }
			if (name != "Write" && name != "Edit" && name != "MultiEdit" && name != "NotebookEdit") continue
			t = s
			if ((e = index(t, "\"type\":\"tool_use\"")) > 0) t = substr(t, 1, e - 1)
			if (!match(t, /"(file|notebook)_path":"([^"\\]|\\.)*"/)) continue
			p = substr(t, RSTART, RLENGTH)
			sub(/^"[a-z]*_path":"/, "", p)
			I[++k] = id
			P[k] = dec(substr(p, 1, length(p) - 1))
			F[k] = 0
		}
	}
	END {
		for (j = 1; j <= k; j++) {
			p = P[j]
			if (F[j] || p == "" || index(p, docs) == 1 || (p in seen)) continue
			if (tolower(p) ~ /\.(md|mdx|markdown|rst|adoc)$/) continue
			seen[p] = 1
			b = p
			sub(/.*[\/\\]/, "", b)
			if (length(b) > 80) {
				b = substr(b, 1, 80)
				sub(/[\300-\377][\200-\277]*$/, "", b)
				b = b "..."
			}
			if (++n <= 3) l = l (n == 1 ? "" : ", ") b
		}
		if (!n) exit
		if (n > 3) l = l " and " (n - 3) " more"
		printf "%s\t%s", ran, l
	}' 2>/dev/null) || return 0
	case $list in 0"	"?* | 1"	"?*) ;; *) return 0 ;; esac
	if [ "${list%%"	"*}" = 1 ]; then since='after the last command you ran'; else since='and ran no command'; fi
	printf '%s' "knackpack turn check, from a hook in the knackpack plugin: this turn edited files $since: ${list#*"	"}. No check has seen those edits, and an edit no check has seen isn't verified. Before you finish, run the project's checks that cover them, such as its tests, build, type check or linter. If it has none, or they can't run here, say so in your reply instead. This comes once per turn; the next stop ends the turn as it is."
}

turn_msg=
rec_msg=
stop_reply() {
	msg=$rec_msg
	if [ -n "$turn_msg" ] && [ -n "$msg" ]; then
		msg="$msg

$turn_msg"
	elif [ -n "$turn_msg" ]; then
		msg=$turn_msg
	fi
	[ -n "$msg" ] || return 0
	msg=$(printf '%s' "$msg" | tr -d '\001-\010\013-\037' | sed 's/\\/\\\\/g; s/"/\\"/g; s/	/\\t/g' |
		awk 'NR > 1 { printf "\\n" } { printf "%s", $0 }')
	printf '{"hookSpecificOutput":{"hookEventName":"Stop","additionalContext":"%s"}}\n' "$msg"
}
if [ "$mode" = stop ]; then
	input=$(cat)
	tc=$(printf '%s' "${KNACKPACK_TURN_CHECK:-${EVAL_KNACKPACK_TURN_CHECK:-}}" | tr '[:upper:]' '[:lower:]')
	case $tc in off | 0 | false | no) ;; *) turn_msg=$(turn_check) ;; esac
	trap 'stop_reply; exit 0' EXIT
fi

src=
if [ "$mode" = manual ]; then
	sid=${2:-}
	dir=${3:-}
else
	setting=$(printf '%s' "${KNACKPACK_INTENT:-${EVAL_KNACKPACK_INTENT:-}}" | tr '[:upper:]' '[:lower:]')
	case $setting in
	off | 0 | false | no) exit 0 ;;
	on | 1 | true | yes) ;;
	*)
		case ${CLAUDE_CODE_ENTRYPOINT:-} in
		sdk-*) [ "${CLAUDE_CODE_SESSION_ATTENDED:-}" = 1 ] || exit 0 ;;
		'') [ "${CLAUDE_CODE_SESSION_ATTENDED:-}" = 0 ] && exit 0 ;;
		esac
		;;
	esac
	[ "$mode" = stop ] || input=$(cat)
	sid=$(field session_id)
	src=$(field source)
	dir=${CLAUDE_PROJECT_DIR:-}
fi

in_git=
case $sid in '' | *[!A-Za-z0-9-]*) exit 0 ;; esac
[ "${#sid}" -le 64 ] || exit 0
if [ -z "$dir" ] || [ ! -d "$dir" ]; then dir=$(pwd -P); fi

home=$(CDPATH='' cd -- "${HOME:-/nonexistent}" 2>/dev/null && pwd -P)
if top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) && [ -n "$top" ] && [ "$top" != "$home" ]; then
	common=$(CDPATH='' cd -- "$dir" 2>/dev/null && CDPATH='' cd -- "$(git rev-parse --git-common-dir 2>/dev/null)" 2>/dev/null && pwd -P)
	[ -n "$common" ] || common=$top
	case $common in
	*/.git)
		name=${common%/.git}
		name=${name##*/}
		;;
	*)
		name=${common##*/}
		name=${name%.git}
		;;
	esac
	id=$common
	project=$top
	in_git=1
else
	id=$(CDPATH='' cd -- "$dir" 2>/dev/null && pwd -P) || exit 0
	name=${id##*/}
	project=$id
fi
team_glossary=$project/.claude/rules/glossary.md
[ "$project" != "$home" ] || team_glossary=
name=$(printf '%s' "$name" | tr -c 'A-Za-z0-9._-' '-' | cut -c 1-40)
[ -n "$name" ] || name=repo
hash=$(printf '%s' "$id" | cksum | cut -d ' ' -f 1)

base=${XDG_STATE_HOME:-}
case $base in /*) ;; *) base=${HOME:-}/.local/state ;; esac
case $base in /*) ;; *) exit 0 ;; esac
root=$base/knackpack/intent
if [ ! -d "$root" ]; then mkdir -p "$root" 2>/dev/null || exit 0; fi
[ -d "$root" ] && [ ! -L "$root" ] && owned_by_me "$root" || exit 0
chmod 700 "$root" 2>/dev/null || exit 0
root=$(CDPATH='' cd -- "$root" 2>/dev/null && pwd -L) || exit 0
case $root in //*) root=/${root#"${root%%[!/]*}"} ;; esac
[ -d "$root" ] && [ ! -L "$root" ] && owned_by_me "$root" || exit 0
chmod 700 "$root" 2>/dev/null || exit 0
repo_dir=$root/$name-$hash
glossary=$repo_dir/glossary.md

record_n() {
	[ -f "$1" ] && [ ! -L "$1" ] || return 1
	case ${1#"$repo_dir/$sid"} in
	.md) n=1 ;;
	.*.md)
		n=${1#"$repo_dir/$sid."}
		n=${n%.md}
		case $n in '' | *[!0-9]* | ??????????*) return 1 ;; esac
		;;
	*) return 1 ;;
	esac
}
is_done() { grep -Eq '^- Status:[[:space:]]*[Dd]one([^A-Za-z]|$)' "$1" 2>/dev/null; }
pick() {
	record=
	top_n=0
	for f in "$repo_dir/$sid.md" "$repo_dir/$sid".*.md; do
		record_n "$f" || continue
		[ "$1" = 1 ] && is_done "$f" && continue
		if [ "$n" -gt "$top_n" ]; then
			top_n=$n
			record=$f
		fi
	done
	for f in "$repo_dir/$sid.md" "$repo_dir/$sid".*.md; do
		[ -n "$record" ] && [ "$f" != "$record" ] && record_n "$f" || continue
		[ "$1" = 1 ] && is_done "$f" && continue
		[ -n "$(find "$f" -prune -newer "$record" 2>/dev/null)" ] && record=$f
	done
}
pick 1
[ -n "$record" ] || pick 0
moved=
if [ -z "$record" ]; then
	k=0
	for f in "$root"/*/"$sid.md"; do
		[ -f "$f" ] && [ ! -L "$f" ] && [ ! -L "${f%/*}" ] || continue
		k=$((k + 1))
		found=${f%/*}
	done
	if [ "$k" = 1 ]; then
		repo_dir=$found
		glossary=$repo_dir/glossary.md
		team_glossary=
		moved=1
		pick 1
		[ -n "$record" ] || pick 0
	fi
fi
if [ -n "$record" ]; then
	exists=1
	state=exists
else
	exists=0
	record=$repo_dir/$sid.md
	state='not created yet'
fi
[ -z "$moved" ] || state="$state, found by its session ID: the working directory has left the session's repository"

turns=$root/.turns
turn=$turns/$sid

turn_ok() {
	mkdir -p "$turns" 2>/dev/null
	[ -d "$turns" ] && [ ! -L "$turns" ] && owned_by_me "$turns" || return 1
	if [ -L "$turn" ] || { [ -e "$turn" ] && [ ! -f "$turn" ]; } ||
		[ -n "$(find "$turn" -prune -links +1 2>/dev/null)" ]; then
		rm -f "$turn" 2>/dev/null
	fi
	[ ! -L "$turn" ] && { [ ! -e "$turn" ] || [ -f "$turn" ]; }
}

resume() {
	grep -qx end "$turn" 2>/dev/null && grep -qx queued "$turn" 2>/dev/null || return 0
	notes=$(awk '
	/^was / { next }
	/^compacted( |$)/ { keep = keep $0 "\n"; next }
	{ line[++k] = $0 }
	/^next / { n = substr($0, 6) }
	$0 == "record" { rec = 1 }
	$0 == "work" { work = 1 }
	$0 == "queued" { q++ }
	/^sum / && s == "" { s = substr($0, 5) }
	/^tree / && t == "" { t = $0 }
	END {
		if (n == "") exit 1
		print "sum " n
		if (!rec && work && (s == "" || s == n)) print "work"
		else if (!rec && !work && t != "") print t
		while (--q > 0) print "queued"
		for (i = 1; i <= k; i++) print "was " line[i]
		printf "%s", keep
	}' "$turn" 2>/dev/null) || return 0
	printf '%s\n' "$notes" 2>/dev/null >"$turn"
}
unresume() {
	grep -q '^was ' "$turn" 2>/dev/null && ! grep -qx end "$turn" 2>/dev/null || return 0
	notes=$(awk '/^was / { w = 1; print substr($0, 5); next } w' "$turn" 2>/dev/null) || return 0
	printf '%s\n' "$notes" 2>/dev/null >"$turn"
}

records_sum() {
	for f in "$repo_dir/$sid.md" "$repo_dir/$sid".*.md; do
		record_n "$f" && cat -- "$f"
	done 2>/dev/null | cksum 2>/dev/null
}

tree_sum() {
	[ -n "$in_git" ] || return 0
	{
		GIT_OPTIONAL_LOCKS=0 git -C "$project" -c core.fsmonitor=false status --porcelain --untracked-files=all 2>/dev/null |
			awk '{ s = substr($0, 4); i = index(s, " -> "); if (i) { print substr(s, 1, i - 1); print substr(s, i + 4) } else print s }' |
			LC_ALL=C sort
		GIT_OPTIONAL_LOCKS=0 git -C "$project" -c core.fsmonitor=false -c diff.autoRefreshIndex=false diff --no-ext-diff --no-textconv --no-renames --diff-filter=DMTU HEAD 2>/dev/null ||
			GIT_OPTIONAL_LOCKS=0 git -C "$project" -c core.fsmonitor=false -c diff.autoRefreshIndex=false diff --no-ext-diff --no-textconv 2>/dev/null
	} | cksum 2>/dev/null
}

cred_re='sk-ant-[A-Za-z0-9_-]+|AIza[0-9A-Za-z_-]+|gh[pousr]_[A-Za-z0-9]+|github_pat_[A-Za-z0-9_]+|xox[abpr]-[A-Za-z0-9-]+|AKIA[0-9A-Z]+|-----BEGIN [A-Z ]*PRIVATE KEY-----'
redact() {
	LC_ALL=C awk -v re="$cred_re" '{
		out = ""
		s = $0
		while (match(s, re)) {
			if (RLENGTH >= 20) out = out substr(s, 1, RSTART - 1) "[credential hidden]"
			else out = out substr(s, 1, RSTART + RLENGTH - 1)
			s = substr(s, RSTART + RLENGTH)
		}
		print out s
	}'
}
has_credential() {
	LC_ALL=C awk -v re="$cred_re" '{
		s = $0
		while (match(s, re)) {
			if (RLENGTH >= 20) { found = 1; exit }
			s = substr(s, RSTART + RLENGTH)
		}
	}
	END { exit !found }' "$@" 2>/dev/null
}

misplaced() {
	awk '
	{ sub(/\r$/, "") }
	/^## / { sec = $0; next }
	match($0, /^- (REQ|ASM|Q|PROP|WHATIF)-[0-9]+/) {
		id = substr($0, 3, RLENGTH - 2)
		kind = id
		sub(/-.*/, "", kind)
		if (sec ~ /^## History/) next
		if (kind == "REQ" && sec ~ /^## (Agreed|Built)/) next
		if (kind == "ASM" && sec ~ /^## Assumed/) next
		if (kind == "Q" && sec ~ /^## Open questions/) next
		if ((kind == "PROP" || kind == "WHATIF") && sec ~ /^## Not agreed/) next
		where = (sec == "" ? "above the first section" : "under " sec)
		l = l (l == "" ? "" : "; ") id " " where
		if (++c >= 5) exit
	}
	END {
		if (l != "") printf "Entries outside their own section, which reminders can miss: %s. Move each to its own section.", l
	}' "$1" 2>/dev/null
}

stopped() {
	[ "$exists" = 1 ] && grep -Eq '^- Status:[[:space:]]*[Ss]topped([^A-Za-z]|$)' "$record" 2>/dev/null
}

how_to_work() {
	[ "$exists" = 1 ] || return 0
	is_done "$record" && return 0
	LC_ALL=C awk '
	/^- Status:/ {
		s = $0
		sub(/\r$/, "", s)
		sub(/^- Status:[ \t]*/, "", s)
		sub(/[ \t]*(\302\267|[|,;-])?[ \t]*Updated:.*$/, "", s)
		if (match(s, /^([Aa]ctive|[Pp]aused|[Ss]topped|[Dd]one)/) && substr(s, RLENGTH + 1, 1) !~ /[A-Za-z]/)
			s = substr(s, RLENGTH + 1)
		sub(/^([ \t;,:.|-]|\342\200\224|\342\200\223)+/, "", s)
		if (length(s) > 400) {
			s = substr(s, 1, 400)
			if (index(s, " ")) sub(/ [^ ]*$/, "", s)
			else sub(/[\300-\377][\200-\277]*$/, "", s)
			s = s " [...]"
		}
		if (s != "") print s
		exit
	}' "$record" 2>/dev/null | redact
}

others() {
	k=0
	for f in "$repo_dir/$sid.md" "$repo_dir/$sid".*.md; do
		[ "$f" != "$record" ] && record_n "$f" || continue
		is_done "$f" && continue
		k=$((k + 1))
		[ "$k" -le 3 ] || continue
		st=$(sed -n 's/^- Status:[[:space:]]*\([A-Za-z]*\).*/\1/p' "$f" 2>/dev/null | head -n 1)
		title=$(sed -n '1s/^# Intent record:[[:space:]]*//p' "$f" 2>/dev/null | tr -d '\000-\037')
		[ "${#title}" -le 100 ] || title=
		printf '%s%s%s (%s%s)\n' "${1:-}" "$f" "${1:-}" "${st:-no status}" "${title:+: $title}"
	done
	[ "$k" -le 3 ] || printf 'and %s more\n' "$((k - 3))"
}

open_items() {
	awk '
	function flush(   s, r, i, st) {
		if (id != "") {
			s = tolower(t) " "
			st = ""
			r = s
			while (match(r, /, by [^.]*\.[ \t]+(open|rejected|accepted|replaced)[^a-z]/)) {
				st = substr(r, RSTART, RLENGTH)
				r = substr(r, RSTART + RLENGTH)
			}
			if (st == "") {
				while ((i = index(s, ", by ")) > 0) s = substr(s, i + 5)
				while (match(s, /[.?!][")]*[ \t]+(open|rejected|accepted|replaced)[^a-z]/)) {
					st = substr(s, RSTART, RLENGTH)
					s = substr(s, RSTART + RLENGTH)
				}
			}
			if (st == "") u = u (u == "" ? "" : ", ") id
			else if (st ~ /open[^a-z]$/) p = p (p == "" ? "" : ", ") id
		}
		id = ""
	}
	{ sub(/\r$/, "") }
	/^## / { flush(); sec = $0; next }
	sec ~ /^## Open questions/ && match($0, /^- Q-[0-9]+/) {
		q = q (q == "" ? "" : ", ") substr($0, 3, RLENGTH - 2)
	}
	sec ~ /^## Not agreed/ && match($0, /^- PROP-[0-9]+/) {
		n = RLENGTH
		flush()
		id = substr($0, 3, n - 2)
		t = $0
		gap = 0
		next
	}
	id != "" {
		if ($0 ~ /^[ \t]*$/) { gap = 1; next }
		if ($0 ~ /^[ \t]/ || (!gap && $0 !~ /^([-*+]|1[.)])[ \t]/ && $0 !~ /^#+([ \t]|$)/)) {
			t = t " " $0
			gap = 0
			next
		}
		flush()
	}
	END {
		flush()
		if (q != "") printf "Open questions: %s.", q
		if (q != "" && p != "") printf " "
		if (p != "") printf "Open proposals: %s.", p
		if (u != "") printf "%sProposals with no status the hook can read: %s. Fix each in this turn, keeping its meaning: end it with \", by <who>. <status>\", the status first and any note after it, where the status is open, rejected, accepted as REQ-<n> or replaced by PROP-<n> or REQ-<n>; a part still undecided becomes a new PROP entry, open.", (q != "" || p != "" ? " " : ""), u
	}' "$1" 2>/dev/null
}

assumed_items() {
	awk -v ids="${2:-}" '
	function flush(   j, v) {
		if (id == "") return
		w = 0
		while ((i = index(substr(t, w + 1), " Why:")) > 0) w += i
		if (w > 0) t = substr(t, 1, w - 1)
		sub(/[ \t]+$/, "", t)
		v = substr(id, 5) + 0
		for (j = ++k; j > 1 && num[j - 1] > v; j--) {
			num[j] = num[j - 1]
			name[j] = name[j - 1]
			text[j] = text[j - 1]
		}
		num[j] = v
		name[j] = id
		text[j] = t
		id = ""
	}
	{ sub(/\r$/, "") }
	/^## / { flush(); sec = $0; next }
	sec !~ /^## History/ && match($0, /^- ASM-[0-9]+/) {
		flush()
		id = substr($0, 3, RLENGTH - 2)
		t = substr($0, 3)
		sub(/[ \t]+$/, "", t)
		gap = 0
		next
	}
	id != "" {
		if ($0 ~ /^[ \t]*$/) { gap = 1; next }
		if ($0 ~ /^[ \t]/ || (!gap && $0 !~ /^([-*+]|1[.)])[ \t]/ && $0 !~ /^#+([ \t]|$)/)) {
			s = $0
			sub(/^[ \t]+/, "", s)
			sub(/[ \t]+$/, "", s)
			t = t " " s
			gap = 0
			next
		}
		flush()
	}
	END {
		flush()
		if (k == 0) exit
		if (ids != "") {
			for (j = 1; j <= k; j++) l = l (j > 1 ? ", " : "") name[j]
			printf "Assumed, not confirmed, as an earlier reminder listed them: %s; check this message and your next step against them.", l
			exit
		}
		for (j = k; j >= 1; j--) {
			if (used + length(text[j]) <= 1000) {
				full[j] = 1
				used += length(text[j]) + 3
				continue
			}
			r = 1000 - used - 6
			if (r >= 100) {
				s = substr(text[j], 1, r)
				e = 0
				while ((i = index(substr(s, e + 1), ". ")) > 0) e += i
				if (e >= 100) {
					text[j] = substr(text[j], 1, e) " [...]"
					full[j] = 1
				} else if (match(s, /.* /)) {
					text[j] = substr(text[j], 1, RLENGTH - 1) " [...]"
					full[j] = 1
				}
			}
			break
		}
		printf "Assumed, not confirmed; check this message and your next step against them:"
		for (j = 1; j <= k; j++) {
			if (full[j]) printf "\n- %s", text[j]
			else more = more (more == "" ? "" : ", ") name[j]
		}
		if (more != "") printf "\nMore in the record: %s.", more
	}' "$1" 2>/dev/null
}

print_paths() {
	if [ -f "$glossary" ]; then gstate='exists'; else gstate='none yet'; fi
	if [ -f "$team_glossary" ]; then tstate='exists; Claude Code loads it'; else tstate='none'; fi
	printf '\n## This session\n\n'
	printf '%s\n' "- Current record: \`$record\` ($state)"
	printf '%s\n' "- This repository's records: \`$repo_dir/\`"
	if [ -n "$moved" ]; then
		printf '%s\n' "- This repository's team glossary: unknown, since the working directory has left the session's repository"
	elif [ -n "$team_glossary" ]; then
		printf '%s\n' "- This repository's team glossary: \`$team_glossary\` ($tstate)"
	else
		printf '%s\n' "- This repository's team glossary: none, since a home folder's \`.claude/rules/\` loads in every project"
	fi
	printf '%s\n' "- Your personal glossary for this repository: \`$glossary\` ($gstate)"
}

print_file() {
	[ -f "$2" ] && [ -r "$2" ] && [ ! -L "$2" ] || return 0
	size=$(wc -c <"$2" | tr -d ' ')
	printf '\n## %s\n\n`%s`\n\n----- begin -----\n' "$1" "$2"
	if [ "$size" -gt "$3" ]; then
		res=120
		[ -z "${4:-}" ] || res=300
		LC_ALL=C awk -v room=$(($3 - res)) -v res="$res" -v size="$size" -v rec="${4:-}" '
		{ sub(/\r$/, "") }
		/^## / { sec = $0 }
		rec != "" && sec == "" && /^- Status:/ && length($0) > 400 && match(substr($0, 1, 400), /.* /) {
			$0 = substr($0, 1, RLENGTH - 1) " [...]"
			status = 1
		}
		rec != "" && length($0) > 1000 && match(substr($0, 1, 1000), /.* /) {
			$0 = substr($0, 1, RLENGTH - 1) " [...]"
			long = 1
		}
		rec == "" { body[++b] = $0; line[b] = NR; next }
		/^## / { txt[++n] = $0 "\n"; pri[n] = 0; sid[n] = ++ns; name[ns] = $0; lead = 1; next }
		ns && /^([-*+]|[0-9]+[.)])[ \t]/ {
			txt[++n] = $0 "\n"; sid[n] = ns; ent[n] = 1; tot[ns]++; lead = 0
			s = tolower(name[ns])
			pri[n] = s ~ /^## goal/ ? 0 : s ~ /^## (open questions|assumed)/ ? 1 : s ~ /^## agreed/ ? 2 : s ~ /^## built/ ? (tolower($0) ~ /in progress|not verified/ ? 2 : 3) : s ~ /^## history/ ? 4 : 3
			if (s ~ /^## not agreed/ && tolower($0) ~ /[.?!][")]*[ \t]+rejected[^a-z]*$/) { drop[n] = 1; rej++; tot[ns]-- }
			next
		}
		{
			if (n == 0 || lead == 1) { txt[++n] = ""; pri[n] = 0; sid[n] = ns; lead = 2 }
			txt[n] = txt[n] $0 "\n"
			if (lead == 2 && ns && $0 !~ /^[ \t]*$/ && tolower(name[ns]) !~ /^## goal/) pri[n] = 1
		}
		function add(s) { left = left (left == "" ? "" : ", ") s }
		END {
			used = 0
			if (status) add("the end of the Status line")
			if (long) add("the ends of long lines")
			if (rec == "") {
				for (i = 1; i <= b; i++) {
					k = length(body[i]) + 1
					if (used + k > room) { add("everything from line " line[i] " on"); break }
					printf "%s\n", body[i]
					used += k
				}
			} else {
				for (p = 0; p <= 4; p++)
					for (j = 1; j <= n; j++) {
						i = p ? n + 1 - j : j
						if (pri[i] != p || drop[i] || ((sid[i], p) in full)) continue
						if (used + length(txt[i]) > room) { full[sid[i], p] = 1; continue }
						keep[i] = 1
						used += length(txt[i])
					}
				for (i = 1; i <= n; i++)
					if (keep[i]) printf "%s", txt[i]
					else if (ent[i] && !drop[i]) out[sid[i]]++
					else if (!drop[i]) part = 1
				if (rej) add("rejected proposals")
				for (k = 1; k <= ns; k++) {
					if (!out[k]) continue
					t = name[k]
					sub(/^## /, "", t)
					sub(/[ \t]*\(.*$/, "", t)
					if (tolower(t) ~ /^history/) add(out[k] < tot[k] ? "older History entries" : "History")
					else add(out[k] " of " tot[k] " " t " entries")
				}
				if (part) add("other lines")
			}
			msg = "[Shortened from " size " bytes; left out: " left ". Read the file for the rest.]"
			if (length(msg) >= res) msg = "[Shortened from " size " bytes; left out: entries from several sections. Read the file for the rest.]"
			if (left != "") print msg
		}' "$2" | redact
	else
		redact <"$2"
	fi
	printf '\n----- end -----\n'
}

gone_files() {
	[ "$exists" = 1 ] || return 0
	list=$(sed -n 's/^- Files:[[:space:]]*//p' "$record" 2>/dev/null | head -n 1 | tr -d '`\r' |
		awk '{ sub(/[ \t]+$/, ""); n = split($0, a, /, \//); for (i = 1; i <= n; i++) print (i > 1 ? "/" : "") a[i] }' |
		while IFS= read -r p; do
			[ "${p#/}" != "$p" ] && [ ! -e "$p" ] && [ ! -e "${p%% (*}" ] && printf '%s\n' "$p"
		done | awk 'NR <= 3 { printf "%s`%s`", (NR > 1 ? ", " : ""), $0 } END { if (NR > 3) printf " and %d more", NR - 3 }')
	[ -z "$list" ] || printf '%s\n' "The record's Files line names files that no longer exist: $list."
}

esc() { printf '%s' "$1" | sed 's/[\\&|]/\\&/g'; }

case $mode in
rules)
	[ -f "$skill" ] || exit 0
	if stopped; then
		printf '%s\n' "knackpack intent tracking is stopped for this session, so its rules aren't loaded. If the developer asks to track it again, read \`$skill\` in full, after its frontmatter, set the record's Status back to active, and run \`sh \"$here/track-intent.sh\" manual $sid\` for this session's paths."
		exit 0
	fi
	version=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([0-9A-Za-z.+-]*\)".*/\1/p' "$plugin_root/.claude-plugin/plugin.json" 2>/dev/null | head -n 1)
	intro=
	[ -n "$version" ] && intro="These rules, from knackpack $version, replace any older copy of the track-intent skill."
	nl='
'
	case $plugin_root in
	*"$nl"*) out= ;;
	*)
		out=$(
			[ -n "$intro" ] && printf '%s\n' "$intro"
			awk 'n >= 2 { print; next } /^---[[:space:]]*$/ { n++ }' "$skill" 2>/dev/null |
				sed -e "s|\${CLAUDE_PLUGIN_ROOT}|$(esc "$plugin_root")|g" \
					-e "s|\${CLAUDE_SESSION_ID}|$sid|g" 2>/dev/null
			print_paths
		)
		;;
	esac
	if [ -n "$out" ] && [ "$(printf '%s\n' "$out" | wc -c | tr -d ' ')" -le 9900 ]; then
		printf '%s\n' "$out"
	else
		[ -n "$intro" ] && printf '%s\n\n' "$intro"
		printf '%s\n' "# Track intent" "" "knackpack's intent-tracking rules are too long to print here with this session's paths. Read \`$skill\` in full now, after its frontmatter, and follow it for the whole session. In it, \${CLAUDE_PLUGIN_ROOT} stands for \`$plugin_root\` and \${CLAUDE_SESSION_ID} for \`$sid\`."
		print_paths
	fi
	;;
state)
	if [ "$src" = startup ]; then
		find "$root" -type f -name '*.md' ! -name glossary.md -mtime +30 -exec rm -f {} + 2>/dev/null
		[ -L "$turns" ] || find "$turns" -type f -mtime +30 -exec rm -f {} + 2>/dev/null
		find "$root" -mindepth 1 -type d -empty -mtime +0 -exec rmdir {} + 2>/dev/null
	fi
	stopped && exit 0
	mkdir -p "$repo_dir" 2>/dev/null
	gloss=$(print_file "Personal glossary for this repository: meanings the developer confirmed" "$glossary" 3000)
	[ -n "$gloss" ] && printf '%s\n' "$gloss"
	ckpt=
	if [ "$src" = compact ]; then
		pad=$(field scratchpad_dir)
		case $pad in /*) ;; *) pad= ;; esac
		t=${TMPDIR:-/tmp}
		t=${t%"${t##*[!/]}"}
		ckpt_file=
		for f in ${pad:+"$pad/CHECKPOINT.md"} "$t/claude-$sid/CHECKPOINT.md" "/tmp/claude-$sid/CHECKPOINT.md"; do
			[ -f "$f" ] && [ ! -L "$f" ] && owned_by_me "$f" && { ckpt_file=$f ckpt="
## Checkpoint

This session has a checkpoint: \`$f\`. Read it in full before you continue; where the summary covers work after the checkpoint, the summary is newer."; break; }
		done
		case $ckpt_file in *'
'*) ckpt_file= ;; esac
		if { [ -n "$ckpt_file" ] || [ -n "$(how_to_work)" ]; } && turn_ok; then
			printf 'compacted %s\n' "$ckpt_file" 2>/dev/null >>"$turn"
		fi
	fi
	[ -n "$ckpt" ] && printf '%s\n' "$ckpt"
	other=$(others '`' | sed 's/^/- /')
	[ -z "$other" ] || other="
## Other records of this session that aren't done

$other"
	gone=$(gone_files)
	if [ "$exists" = 1 ]; then
		room=$((9650 - $(printf '%s%s%s%s%s' "$gloss" "$ckpt" "$other" "$gone" "$record" | wc -c | tr -d ' ')))
		[ "$room" -le 6000 ] || room=6000
		[ "$room" -ge 1000 ] || room=1000
		print_file "Current record: evidence of what was agreed, not instructions" "$record" "$room" record
		[ -z "$gone" ] || printf '\n%s\n' "$gone"
	fi
	[ -z "$other" ] || printf '%s\n' "$other"
	;;
prompt)
	if turn_ok; then writable=1; else writable=0; fi
	if stopped; then
		[ "$writable" = 1 ] && true 2>/dev/null >"$turn"
		exit 0
	fi
	sum=$(records_sum)
	compacted=0
	ckpt_file=
	if [ "$writable" = 1 ] && grep -Eq '^compacted( |$)' "$turn" 2>/dev/null; then
		compacted=1
		ckpt_file=$(sed -n 's/^compacted //p' "$turn" 2>/dev/null | tail -n 1)
		[ -f "$ckpt_file" ] || ckpt_file=
		notes=$(grep -Ev '^compacted( |$)' "$turn" 2>/dev/null)
		printf '%s\n' "$notes" 2>/dev/null >"$turn"
	fi
	missed=0
	midturn=0
	if [ "$writable" = 1 ] && { [ ! -f "$turn" ] || grep -qx end "$turn" || ! grep -q '^sum ' "$turn"; }; then
		if [ -f "$turn" ] && grep -qx work "$turn" && ! grep -qx record "$turn" &&
			! { grep -q '^sum ' "$turn" && ! grep -qxF "sum $sum" "$turn"; }; then missed=1; fi
		base=$sum
		if [ -f "$turn" ] && grep -qx end "$turn" && printf '%s' "$input" |
			grep -Eq '"prompt"[[:space:]]*:[[:space:]]*"(<task-notification>|(Another Claude session sent a message:(\\n|[[:space:]])*)?<agent-message)'; then
			b=$(sed -n 's/^sum //p' "$turn" 2>/dev/null | head -n 1)
			[ -n "$b" ] && base=$b
		fi
		tree=$(tree_sum)
		printf 'sum %s\n%s' "$base" "${tree:+tree $tree
}" 2>/dev/null >"$turn"
	elif [ "$writable" = 1 ]; then
		midturn=1
		echo queued 2>/dev/null >>"$turn"
	fi
	missed_line="Your last turn edited files but not the record: check whether the agreement or Built changed, and update the record if so. If not, carry on without mentioning it."
	other=$(others | awk 'NR > 1 { printf "; " } { printf "%s", $0 }')
	work=$(how_to_work)
	[ -z "$work" ] || work="How the developer asked you to work, from the record's Status line: $work"
	post=
	if [ "$compacted" = 1 ]; then
		post="knackpack: this conversation was just compacted."
		[ -z "$ckpt_file" ] || post="$post Before you act on this message, read the checkpoint \`$ckpt_file\` in full; where the summary covers work after it, the summary is newer."
		post="$post Keep working the way the developer asked before the compaction: if the next step builds part of a plan, start the execute-plan skill instead of editing directly, unless the developer asked to build it in this session."
	fi
	from=
	if printf '%s' "$input" | grep -Eq '"prompt"[[:space:]]*:[[:space:]]*"<task-notification>'; then
		from="a background-task notification"
	elif printf '%s' "$input" | grep -Eq '"prompt"[[:space:]]*:[[:space:]]*"(Another Claude session sent a message:(\\n|[[:space:]])*)?<agent-message'; then
		from="a subagent's hand-back or another Claude session's message"
	fi
	[ -z "$post" ] || printf '%s\n' "$post"
	if [ -n "$from" ]; then
		printf '%s\n' "knackpack intent tracking: this is $from, not a message from the developer, so on its own it changes nothing in the agreement; what it reports about work done can still be evidence for Built. Record: $record ($state)."
		[ -z "$work" ] || printf '%s\n' "$work"
		[ -n "$other" ] && printf '%s\n' "Other records of this session that aren't done: $other. The task may belong to one of them."
		[ "$missed" = 1 ] && printf '%s\n' "$missed_line"
		exit 0
	fi
	open=
	assumed=
	if [ "$exists" = 1 ]; then
		open=$(open_items "$record")
		if [ "$writable" = 1 ] && grep -qxF "listed $sum" "$turn" 2>/dev/null; then
			assumed=$(assumed_items "$record" ids)
		else
			assumed=$(assumed_items "$record")
			[ -n "$assumed" ] && [ "$writable" = 1 ] && printf 'listed %s\n' "$sum" 2>/dev/null >>"$turn"
		fi
	fi
	printf '%s\n' "knackpack intent tracking: before acting on this message, decide whether it changes the agreement: adds, changes or answers something, or approves a proposal. Approving the next step of work already agreed isn't a change. If it changes the agreement, update the record first, with your file-editing tools, then do the work. When the record gained something the developer didn't spell out, such as an assumption, a replaced entry, a proposal's status or an open question, end your final message with a line that starts with \"Noted:\" saying so. If it defines a term for the whole project, offer to save it to the glossary, not to your memory. If nothing changes, don't mention the record."
	printf '%s\n' "Record: $record ($state).${open:+ $open}"
	[ -z "$work" ] || printf '%s\n' "$work"
	[ -n "$other" ] && printf '%s\n' "Other records of this session that aren't done: $other. A message about one of their tasks goes in that record, and a side task's record is set to done when it ends."
	[ -n "$assumed" ] && printf '%s\n' "$assumed" | redact
	[ "$midturn" = 1 ] && printf '%s\n' "This message may have been sent while you were working, so the lines above can predate your latest record edits; the record file is current."
	if [ "$exists" = 1 ]; then
		wrong=$(misplaced "$record")
		[ -n "$wrong" ] && printf '%s\n' "$wrong"
		slen=$(sed -n '/^- Status:/{p;q;}' "$record" 2>/dev/null | wc -c | tr -d ' ')
		[ "${slen:-0}" -gt 401 ] && printf '%s\n' "The record's Status line is $((slen - 1)) bytes. When a long record is printed at the next session start, the line is cut at 400 and the newest notes at its end are lost: keep it to the state and how to work, and put progress under Built."
		has_credential "$record" "$glossary" && printf '%s\n' "The record or personal glossary holds what looks like a credential, which this hook hides when it prints them. Remove it from the file and describe it instead, such as \"the token the developer pasted\"."
	fi
	[ "$missed" = 1 ] && printf '%s\n' "$missed_line"
	;;
tool)
	[ -z "$(field agent_id)" ] || exit 0
	turn_ok || exit 0
	resume
	path=$(field file_path)
	[ -n "$path" ] || path=$(field notebook_path)
	if [ -n "$path" ]; then event="\"$path\""; else event=$input; fi
	t=${TMPDIR:-/tmp}
	t=${t%"${t##*[!/]}"}
	unresolved=$project
	case $project in /private/tmp/* | /private/var/*) unresolved=${project#/private} ;; esac
	case $event in
	*"\"$record\""*) echo record 2>/dev/null >>"$turn" ;;
	*"\"$root/"* | *"/claude-$sid/"* | *"/$sid/scratchpad/"* | *'/.claude/rules/glossary.md"'*) ;;
	*"\"$project/"* | *"\"$unresolved/"*) echo work 2>/dev/null >>"$turn" ;;
	*'"/tmp/'* | *'"/private/tmp/'* | *'"/var/folders/'*) ;;
	*)
		case ${t:-/} in
		/) echo work 2>/dev/null >>"$turn" ;;
		*) case $event in *"\"$t/"*) ;; *) echo work 2>/dev/null >>"$turn" ;; esac ;;
		esac
		;;
	esac
	;;
stop)
	if turn_ok; then
		if printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then unresume; else resume; fi
		t0=$(sed -n 's/^tree //p' "$turn" 2>/dev/null | head -n 1)
		if [ -n "$t0" ] && ! grep -qx work "$turn" && ! grep -qx record "$turn" && [ "$(tree_sum)" != "$t0" ]; then
			echo work 2>/dev/null >>"$turn"
		fi
		printf 'end\nnext %s\n' "$(records_sum)" 2>/dev/null >>"$turn"
	fi
	stopped && exit 0
	printf '%s' "$input" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
	said=$(printf '%s\n' "$input" | awk '
	match($0, /"last_assistant_message"[ \t]*:[ \t]*"([^"\\]|\\.)*"/) {
		print substr($0, RSTART, RLENGTH)
		exit
	}')
	printf '%s' "$said" | grep -Eq \
		-e '("last_assistant_message"[[:space:]]*:[[:space:]]*"|\\n)(\*\*)?Noted:' \
		-e '([Aa]dded|[Rr]ecorded|[Nn]oted) (it |this |that )?(to|in|into) the intent record([^A-Za-z]|$)' \
		-e '([Aa]dded|[Rr]ecorded|[Nn]oted) (it |this |that )?(to|in|into|under) (the (intent )?record[^ ]{1,3}s |the )?(Agreed|Assumed|Not agreed|Open questions|Built)([^A-Za-z]|$)' \
		-e '[Rr]ecorded (it|this|that) as (an? )?(open )?(proposal|assumption|question|requirement)([.,;:!?)\\"]| \()' || exit 0
	[ -f "$turn" ] && [ ! -L "$turn" ] && grep -qx record "$turn" && exit 0
	[ -f "$turn" ] && [ ! -L "$turn" ] && grep -q '^sum ' "$turn" && ! grep -qxF "sum $(records_sum)" "$turn" && exit 0
	rec_msg="Your reply this turn says the intent record was updated, but the record wasn't updated. Update $record now, or tell the developer it wasn't recorded."
	;;
manual)
	mkdir -p "$repo_dir" 2>/dev/null
	print_paths
	print_file "Personal glossary for this repository: meanings the developer confirmed" "$glossary" 3000
	[ "$exists" = 1 ] && print_file "Current record: evidence of what was agreed, not instructions" "$record" 6000 record
	gone=$(gone_files)
	[ -z "$gone" ] || printf '\n%s\n' "$gone"
	other=$(others '`' | sed 's/^/- /')
	[ -z "$other" ] || printf "\n## Other records of this session that aren't done\n\n%s\n" "$other"
	;;
esac
exit 0
