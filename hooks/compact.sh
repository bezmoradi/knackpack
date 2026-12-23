#!/bin/sh

umask 077
trap 'exit 0' EXIT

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

gate() {
	gs=$(printf '%s' "${KNACKPACK_COMPACT_GATE:-${EVAL_KNACKPACK_COMPACT_GATE:-}}" | tr '[:upper:]' '[:lower:]')
	case $gs in on | 1 | true | yes) ;; *) return 0 ;; esac
	case ${CLAUDE_CODE_ENTRYPOINT:-} in
	sdk-*) [ "${CLAUDE_CODE_SESSION_ATTENDED:-}" = 1 ] || return 0 ;;
	'') [ "${CLAUDE_CODE_SESSION_ATTENDED:-}" = 0 ] && return 0 ;;
	esac
	input=$(cat)
	sid=$(field session_id)
	case $sid in '' | *[!A-Za-z0-9-]*) return 0 ;; esac
	[ "${#sid}" -le 64 ] || return 0
	base=${XDG_STATE_HOME:-}
	case $base in /*) ;; *) base=${HOME:-}/.local/state ;; esac
	case $base in /*) ;; *) return 0 ;; esac
	dir=$base/knackpack/compact
	if [ ! -d "$dir" ]; then mkdir -p "$dir" 2>/dev/null || return 0; fi
	[ -d "$dir" ] && [ ! -L "$dir" ] && owned_by_me "$dir" || return 0
	chmod 700 "$dir" 2>/dev/null || return 0
	m=$dir/$sid
	[ ! -L "$m" ] || return 0
	[ ! -e "$m" ] || owned_by_me "$m" || return 0
	find "$dir" -type f -mtime +30 -exec rm -f {} + 2>/dev/null
	[ "$(field trigger)" = manual ] || { printf '%s\n' "$m"; return 0; }
	case $(field custom_instructions | tr '[:upper:]' '[:lower:]') in
	*skip-checkpoint*) printf '%s\n' "$m"; return 0 ;;
	esac
	pad=$(field scratchpad_dir)
	case $pad in /*) ;; *) pad= ;; esac
	t=${TMPDIR:-/tmp}
	t=${t%"${t##*[!/]}"}
	for f in ${pad:+"$pad/CHECKPOINT.md"} "$t/claude-$sid/CHECKPOINT.md" "/tmp/claude-$sid/CHECKPOINT.md"; do
		[ -f "$f" ] && [ ! -L "$f" ] && owned_by_me "$f" || continue
		if [ ! -e "$m" ] || [ -n "$(find "$f" -newer "$m" 2>/dev/null)" ]; then
			printf '%s\n' "$m"
			return 0
		fi
	done
	return 1
}

if mark=$(gate); then
	[ -z "$mark" ] || touch "$mark" 2>/dev/null
else
	printf '%s\n' "knackpack: this session has no checkpoint saved since its last compaction, so this /compact was stopped. Run /knackpack:checkpoint, then /compact again, or run /compact skip-checkpoint to compact without one. KNACKPACK_COMPACT_GATE=on turns this check on." >&2
	trap - EXIT
	exit 2
fi

setting=$(printf '%s' "${KNACKPACK_COMPACT:-${EVAL_KNACKPACK_COMPACT:-}}" | tr '[:upper:]' '[:lower:]')
case $setting in off | 0 | false | no) exit 0 ;; esac

cat <<'EOF'
From knackpack: this summary will already quote the developer's messages, but what you found out yourself is what summaries most often drop, so keep that too, with exact values:
- the results of the commands, scripts, tests and searches you ran: the numbers, names, paths and errors they produced;
- each cause you diagnosed, each explanation you gave and each decision you made, with its reason;
- the approaches you tried or rejected, and why;
- every file you created or changed, and where you saved reports, briefs, plans and checkpoints, by absolute path.
Keep how the developer asked the work to be done, word for word, such as who implements it (this session, or subagents it orchestrates) and which skill is driving it, such as execute-plan: a summary that keeps what was built but drops how lets the next context switch to doing the work differently.
If your last reply asked the developer questions or offered numbered options, copy them word for word, with their numbering and the heading they sat under, since the developer may answer with just a number.
If you saved a checkpoint to resume the current task from, such as CHECKPOINT.md, say in the next step to read it in full before continuing, by its absolute path, and that this summary is newer where it covers later work.
EOF
