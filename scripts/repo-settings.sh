settings_file_names() {
	[ -f "$1" ] && grep -q -F -e "$2" -e '\u' -- "$1" 2>/dev/null
}

settings_naming() {
	_kp_top=$(git rev-parse --show-toplevel 2>/dev/null) || return 0
	_kp_top=$(cd -P -- "$_kp_top" && pwd -P) && _kp_dir=$(pwd -P) || return 1
	while :; do
		_kp_s=$_kp_dir/.claude/settings.json
		if settings_file_names "$_kp_s" "$1"; then
			printf '%s\n' "${_kp_s#"$_kp_top"/}"
			return 0
		fi
		[ "$_kp_dir" != "$_kp_top" ] || break
		case $_kp_dir in "$_kp_top"/*) _kp_dir=${_kp_dir%/*} ;; *) break ;; esac
	done
	_kp_tracked=$(git -C "$_kp_top" -c core.quotepath=off ls-files -- ':(glob)**/.claude/settings.json' ':(glob)**/.claude/settings.local.json' 2>/dev/null) ||
		return 1
	printf '%s\n' "$_kp_tracked" | while IFS= read -r _kp_f; do
		[ -n "$_kp_f" ] && settings_file_names "$_kp_top/$_kp_f" "$1" && { printf '%s\n' "$_kp_f"; break; }
	done
	return 0
}
