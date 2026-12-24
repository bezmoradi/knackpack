#!/bin/sh
usage() {
	printf 'usage: sh scripts/no-comments.sh [<commit> | --staged]\n' >&2
	exit 2
}
fail() {
	printf 'no-comments: %s\n' "$1" >&2
	exit 2
}
[ "$#" -le 1 ] || usage
case ${1-} in --staged) ;; -*) usage ;; esac
top=$(git rev-parse --show-toplevel 2>/dev/null) || fail "not inside a git repository"
cd "$top" || fail "can't enter $top"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/knackpack-no-comments.XXXXXX") || fail "can't make a temporary folder"
trap 'rm -rf "$tmp"' EXIT
trap 'exit 2' INT TERM HUP

if [ "$#" = 1 ]; then
	if [ "$1" = --staged ]; then
		tree=$(git write-tree) || fail "can't read the staged files"
	else
		tree=$(git rev-parse --verify --quiet "$1^{commit}") || fail "no commit $1"
	fi
	mkdir "$tmp/tree" && GIT_INDEX_FILE=$tmp/index git read-tree "$tree" && GIT_INDEX_FILE=$tmp/index git checkout-index --all --prefix="$tmp/tree/" ||
		fail "can't read the files of $1"
	git -c core.quotePath=false ls-tree -r --name-only "$tree" >"$tmp/files" || fail "can't list the files of $1"
	cd "$tmp/tree" || fail "can't enter $tmp/tree"
else
	git -c core.quotePath=false ls-files --cached --others --exclude-standard >"$tmp/listed" &&
		git -c core.quotePath=false ls-files --deleted >"$tmp/deleted" || fail "can't list the files"
	LC_ALL=C sort -u "$tmp/listed" >"$tmp/present" && LC_ALL=C sort -u "$tmp/deleted" >"$tmp/gone" &&
		LC_ALL=C comm -23 "$tmp/present" "$tmp/gone" >"$tmp/files" || fail "can't list the files"
fi
[ -s "$tmp/files" ] || fail "found no files to check"

LC_ALL=C awk '
function report(what) { if (collecting) return; print file ":" line_no ": " what; bad++ }
function comment() { if (line_no != last_comment) report("comment"); last_comment = line_no }

function push(kind) { depth++; frame[depth] = kind; cases[depth] = 0; command_next[depth] = 1; command[depth] = ""; redirected[depth] = 0 }
function pop() { depth-- }
function shell_start() {
	depth = 0; push("code"); heredocs = 0; reading = 0; in_word = 0; word = ""; continued = 0; embedded = ""
}
function end_word(  k) {
	if (!in_word) return
	in_word = 0; embedded = ""
	k = depth
	if (redirected[k]) redirected[k] = 0
	else if (!command_next[k]) { if (word == "in" && cases[k]) command_next[k] = 1; else argument(k) }
	else if (word == "case") { cases[k]++; command_next[k] = 0; command[k] = "" }
	else if (word == "esac") { if (cases[k]) cases[k]-- }
	else if (word ~ /^(then|do|else|elif|if|while|until|!|[{]|[}]|fi|done)$/) command_next[k] = 1
	else if (word !~ /^[A-Za-z_][A-Za-z0-9_]*=/) { command[k] = word; command_next[k] = 0; values_left[k] = 0; program_seen[k] = 0 }
	word = ""
}
function argument(k) {
	if (values_left[k]) { values_left[k]--; return }
	if (word ~ /^(-f|--file|--from-file)/) program_seen[k] = 1
	else if (word ~ /^(-[FvL]|--assign|--field-separator|--indent)$/) values_left[k] = 1
	else if (word ~ /^--(arg|argjson|slurpfile|rawfile)$/) values_left[k] = 2
	else if (word !~ /^-/) program_seen[k] = 1
}
function program_language() {
	if (in_word || command_next[depth] || redirected[depth] || values_left[depth] || program_seen[depth]) return ""
	if (command[depth] ~ /^[gmn]?awk$/) return "awk"
	return command[depth] == "jq" ? "jq" : ""
}
function assigned_language(  name) {
	if (word !~ /^[A-Za-z_][A-Za-z0-9_]*=$/) return ""
	if (!command_next[depth] && command[depth] !~ /^(export|local|readonly)$/) return ""
	name = substr(word, 1, length(word) - 1)
	return (name in program_variables) ? program_variables[name] : ""
}
function embedded_in_string() {
	return (embedded == "awk" && awk_open != "") || (embedded == "jq" && jq_string[jq_depth])
}
function note_program_variable(s,  language, name) {
	language = embedded_in_string() ? "" : (embedded != "" ? embedded : program_language())
	if (language == "" || !match(s, /^"[$][{]?[A-Za-z_][A-Za-z0-9_]*[}]?"/)) return
	name = substr(s, 1, RLENGTH); gsub(/["${}]/, "", name)
	program_variables[name] = language
}
function start_embedded(  language) {
	if (embedded != "") return
	language = in_word ? assigned_language() : program_language()
	if (language == "") return
	embedded = language
	if (language == "awk") awk_start(); else jq_start()
}
function scan_embedded(text) {
	if (embedded == "awk") awk_line(text)
	else if (embedded == "jq") jq_line(text)
}
function heredoc_word(s,  c, w, q) {
	strip_tabs[heredocs + 1] = 0
	if (substr(s, 1, 1) == "-") { strip_tabs[heredocs + 1] = 1; s = substr(s, 2) }
	sub(/^[ \t]+/, "", s)
	w = ""; q = ""
	while (s != "") {
		c = substr(s, 1, 1)
		if (q != "") { if (c == q) q = ""; else w = w c }
		else if (c == "\"" || c == "\047") q = c
		else if (c == "\\") { s = substr(s, 2); w = w substr(s, 1, 1) }
		else if (c ~ /[ \t\r;&|<>()]/) break
		else w = w c
		s = substr(s, 2)
	}
	heredocs++; delimiter[heredocs] = w
	return s
}
function shell_line(s,  c, two, kind, n, body, quoted) {
	if (reading) {
		body = s; sub(/\r$/, "", body)
		if (strip_tabs[reading]) sub(/^\t+/, "", body)
		if (body == delimiter[reading]) { if (reading < heredocs) reading++; else { reading = 0; heredocs = 0 } }
		return
	}
	if (!continued && frame[depth] == "code") { end_word(); command_next[depth] = 1 }
	continued = 0
	while (s != "") {
		kind = frame[depth]; c = substr(s, 1, 1)
		if (kind == "single") {
			n = index(s, "\047")
			scan_embedded(n ? substr(s, 1, n - 1) : s)
			if (!n) return
			s = substr(s, n + 1); pop(); continue
		}
		if (c == "\\") {
			if (length(s) == 1) { continued = 1; return }
			if (kind == "code") { in_word = 1; word = word substr(s, 1, 2) }
			s = substr(s, 3); continue
		}
		if (kind == "ansi") {
			if (c == "\047") pop()
			s = substr(s, 2); continue
		}
		two = substr(s, 1, 2)
		if (two == "$(") {
			if (kind == "code") { in_word = 1; word = word two }
			if (substr(s, 3, 1) == "(") { push("arithmetic"); parens[depth] = 0; s = substr(s, 4) }
			else { outer_word[depth] = word; outer_embedded[depth] = embedded; push("code"); in_word = 0; word = ""; embedded = ""; s = substr(s, 3) }
			continue
		}
		if (two == "${") {
			if (kind == "code") { in_word = 1; word = word two }
			quoted = (kind == "double" || kind == "quoted_brace")
			push(quoted ? "quoted_brace" : "brace"); s = substr(s, 3)
			if (match(s, /^[A-Za-z0-9_]*[#%\/]/)) { frame[depth] = "brace"; s = substr(s, RLENGTH + 1) }
			continue
		}
		if (c == "`") {
			if (in_backtick && kind == "code") { end_word(); pop(); in_word = outer_in_word; word = outer_word[depth]; embedded = outer_embedded[depth]; delete outer_word[depth]; in_backtick = 0 }
			else { if (kind == "code") in_word = 1; outer_in_word = in_word; outer_word[depth] = word; outer_embedded[depth] = embedded; in_backtick = 1; push("code"); in_word = 0; word = ""; embedded = "" }
			s = substr(s, 2); continue
		}
		if (kind == "double") {
			if (c == "\"") pop()
			else if (match(s, /^[^"\\$`]+/)) { s = substr(s, RLENGTH + 1); continue }
			s = substr(s, 2); continue
		}
		if (kind == "arithmetic") {
			if (c == "(") parens[depth]++
			else if (c == ")") {
				if (parens[depth]) parens[depth]--
				else { pop(); s = substr(s, 2) }
			}
			s = substr(s, 2); continue
		}
		if (c == "\"") {
			if (kind == "code") note_program_variable(s)
			if (kind == "code") { in_word = 1; word = word c }
			push("double"); s = substr(s, 2); continue
		}
		if (kind == "quoted_brace" || kind == "brace") {
			if (c == "}") pop()
			else if (c == "\047" && kind == "brace") push("single")
			s = substr(s, 2); continue
		}
		if (c == "\047") {
			s = substr(s, 2)
			if (word ~ /[$]$/) push("ansi")
			else { start_embedded(); push("single") }
			in_word = 1; word = word c; continue
		}
		if (c == "#" && !in_word) { comment(); n = in_backtick ? index(s, "`") : 0; if (!n) break; s = substr(s, n); continue }
		if (c ~ /[ \t\r]/) { end_word(); s = substr(s, 2); continue }
		if (c == ";" || c == "&" || c == "|") { end_word(); command_next[depth] = 1; command[depth] = ""; s = substr(s, 2); continue }
		if (c == "<" || c == ">") {
			if (word ~ /^[0-9]+$/) { in_word = 0; word = "" }
			end_word()
			if (two == "<<" && substr(s, 3, 1) != "<") { s = heredoc_word(substr(s, 3)); continue }
			match(s, /^(<<<|>>|[<>]&|<>|>[|]|[<>])/); s = substr(s, RLENGTH + 1); redirected[depth] = 1
			continue
		}
		if (c == "(") { end_word(); push("code"); s = substr(s, 2); continue }
		if (c == ")") {
			end_word(); s = substr(s, 2)
			if (cases[depth]) { command_next[depth] = 1; command[depth] = ""; continue }
			if (depth == 1) { unreadable = 1; return }
			pop()
			if (depth in outer_word) { in_word = 1; word = outer_word[depth]; embedded = outer_embedded[depth]; delete outer_word[depth] }
			else command_next[depth] = 1
			continue
		}
		in_word = 1
		if (match(s, /^[^] \t\r;&|<>()"\047`$\\]+/)) { word = word substr(s, 1, RLENGTH); s = substr(s, RLENGTH + 1) }
		else { word = word c; s = substr(s, 2) }
	}
	if (heredocs && frame[depth] == "code") { end_word(); reading = 1 }
}
function shell_end() {
	if (!reading) end_word()
	if (reading || depth != 1 || cases[1] || unreadable) report("the shell code here cannot be read to its end, so it was not checked")
	unreadable = 0; in_backtick = 0; split("", outer_word)
}

function awk_start() { operand = 0; awk_open = "" }
function awk_line(s,  c) {
	if (awk_open == "") operand = 0
	while (s != "") {
		c = substr(s, 1, 1)
		if (awk_open != "") {
			if (c == "\\") { s = substr(s, 3); continue }
			if (awk_open == "/" && c == "[") awk_open = "["
			else if (awk_open == "[") { if (c == "]" && !bracket_first) awk_open = "/" }
			else if (c == awk_open) { awk_open = ""; operand = 1 }
			bracket_first = (awk_open == "[" && (c == "[" || (bracket_first && c == "^")))
			s = substr(s, 2); continue
		}
		if (c == "#") { comment(); return }
		if (c == "\"") { awk_open = c; bracket_first = 0 }
		else if (c == "/" && !operand) { awk_open = c; bracket_first = 0 }
		else if (match(s, /^[A-Za-z0-9_.]+/)) {
			operand = (substr(s, 1, RLENGTH) !~ /^(return|print|printf|in|if|while|else|do|delete|exit|getline)$/)
			s = substr(s, RLENGTH + 1); continue
		}
		else if (c !~ /[ \t\r]/) operand = (c ~ /[])$]/)
		s = substr(s, 2)
	}
}

function jq_start() { jq_depth = 0; jq_string[0] = 0 }
function jq_line(s,  c) {
	while (s != "") {
		c = substr(s, 1, 1)
		if (jq_string[jq_depth]) {
			if (substr(s, 1, 2) == "\\(") { jq_depth++; jq_string[jq_depth] = 0; jq_parens[jq_depth] = 0; s = substr(s, 3); continue }
			if (c == "\\") { s = substr(s, 3); continue }
			if (c == "\"") jq_string[jq_depth] = 0
		}
		else if (c == "#") { comment(); return }
		else if (c == "\"") jq_string[jq_depth] = 1
		else if (c == "(" && jq_depth) jq_parens[jq_depth]++
		else if (c == ")" && jq_depth) { if (jq_parens[jq_depth]) jq_parens[jq_depth]--; else jq_depth-- }
		s = substr(s, 2)
	}
}

function yaml_start() { yaml_open = ""; block = 0; script = 0; flow = 0 }
function yaml_end() { if (script) { shell_end(); script = 0 } }
function yaml_line(s,  indent, c, column, dash, key, start) {
	match(s, /^ */); indent = RLENGTH
	if (block) {
		if (s ~ /^[ \t\r]*$/) { if (script) shell_line(""); return }
		if (block_indent < 0 && indent > block_parent) block_indent = indent
		if (block_indent >= 0 && indent >= block_indent) { if (script) shell_line(substr(s, block_indent + 1)); return }
		yaml_end(); block = 0
	}
	column = 0; key = ""; dash = -1; start = (yaml_open == "")
	if (start) {
		while (match(s, /^ *- /) || match(s, /^ *-$/)) { column += RLENGTH; dash = column - (s ~ /^ *- / ? 2 : 1); s = substr(s, RLENGTH + 1) }
		if (match(s, /^ +/)) { column += RLENGTH; s = substr(s, RLENGTH + 1) }
		if (match(s, /^[A-Za-z0-9_-]+:/)) key = substr(s, 1, RLENGTH - 1)
	}
	blank_before = 1
	while (s != "") {
		c = substr(s, 1, 1)
		if (yaml_open != "") {
			if (c == "\\" && yaml_open == "\"") { s = substr(s, 3); continue }
			if (c == "\047" && yaml_open == c && substr(s, 2, 1) == c) { s = substr(s, 3); continue }
			if (c == yaml_open) { yaml_open = ""; start = 0; blank_before = 0 }
			s = substr(s, 2); continue
		}
		if (c == "#" && blank_before) { comment(); return }
		if (start && (c == "\"" || c == "\047")) { yaml_open = c; s = substr(s, 2); continue }
		if (start && !flow && match(s, /^[|>][-+0-9]*[ \t\r]*(#.*)?$/)) {
			if (index(s, "#")) comment()
			block = 1; block_indent = -1; block_parent = (key != "") ? column : dash
			if (match(s, /^[|>][-+]?[1-9]/)) block_indent = (block_parent < 0 ? 0 : block_parent) + substr(s, RLENGTH, 1)
			script = (key == "run" && file ~ /^[.]github\//)
			if (script) shell_start()
			return
		}
		if (c ~ /[ \t\r]/) blank_before = 1
		else {
			blank_before = 0
			if (c == "[" || c == "{") { if (start || flow) flow++; start = 1 }
			else if ((c == "]" || c == "}") && flow) { flow--; start = 0 }
			else if ((c == ":" && substr(s, 2, 1) ~ /^[ \t\r]?$/) || (c == "," && flow)) start = 1
			else if (c != "&" && c != "!") start = 0
		}
		s = substr(s, 2)
	}
}

function json_line(s,  c, two) {
	while (s != "") {
		c = substr(s, 1, 1); two = substr(s, 1, 2)
		if (json_open == "\"") {
			if (c == "\\") { s = substr(s, 3); continue }
			if (c == "\"") json_open = ""
			else if (match(s, /^[^"\\]+/)) { s = substr(s, RLENGTH + 1); continue }
		}
		else if (json_open == "*") { comment(); if (two == "*/") { json_open = ""; s = substr(s, 3); continue } }
		else if (two == "//") { comment(); return }
		else if (two == "/*") { comment(); json_open = "*"; s = substr(s, 3); continue }
		else if (c == "\"") json_open = c
		s = substr(s, 2)
	}
}

function toml_line(s,  c, three) {
	while (s != "") {
		c = substr(s, 1, 1); three = substr(s, 1, 3)
		if (toml_open != "") {
			if (c == "\\" && substr(toml_open, 1, 1) == "\"") { s = substr(s, 3); continue }
			if (substr(s, 1, length(toml_open)) == toml_open) { s = substr(s, length(toml_open) + 1); toml_open = ""; continue }
		}
		else if (c == "#") { comment(); return }
		else if (three == "\"\"\"" || three == "\047\047\047") { toml_open = three; s = substr(s, 4); continue }
		else if (c == "\"" || c == "\047") toml_open = c
		s = substr(s, 2)
	}
}

function kind_of(path,  name) {
	name = path; sub(/^.*\//, "", name)
	if (name == "LICENSE" || name ~ /[.]md$/) return "prose"
	if (name == ".gitignore") return "ignore"
	if (name ~ /[.]sh$/ || path ~ /^[.]githooks\/[^.\/]+$/) return "shell"
	if (name ~ /[.]toml$/) return "toml"
	if (name ~ /[.]awk$/) return "awk"
	if (name ~ /[.]ya?ml$/) return "yaml"
	if (name ~ /[.]json[cl]?$/) return "json"
	if (name ~ /[.]txt$/) return "text"
	return ""
}
function read_file(type,  line, status) {
	line_no = 0; last_comment = 0
	if (type == "shell") shell_start()
	else if (type == "awk") awk_start()
	else if (type == "yaml") yaml_start()
	json_open = ""; toml_open = ""
	while ((status = (getline line < file)) > 0) {
		line_no++
		if (type == "shell") { if (line_no > 1 || line !~ /^#!/) shell_line(line) }
		else if (type == "awk") awk_line(line)
		else if (type == "yaml") yaml_line(line)
		else if (type == "json") json_line(line)
		else if (type == "toml") toml_line(line)
		else if (type == "ignore") { if (line ~ /^#/) comment() }
		else if (type == "text") { if (line ~ /(^|[ \t])#/) comment() }
	}
	if (status < 0) { report("cannot be read"); return }
	close(file)
	if (type == "shell") shell_end()
	else if (type == "yaml") yaml_end()
}
function scan(  type) {
	type = kind_of(file); line_no = 0
	if (type == "") { report("a file type this check does not know; teach scripts/no-comments.sh to read it"); return }
	split("", program_variables)
	if (type == "shell" || type == "yaml") { collecting = 1; read_file(type); collecting = 0 }
	read_file(type)
}
{ file = $0; scan(); files++ }
END {
	if (!files) { print "no-comments: no files were read"; exit 2 }
	if (bad) { print "no-comments: " bad " problem(s) in " files " files; remove each comment, and put what it says that the code does not into a name, the documentation or the commit message"; exit 1 }
	print "no-comments: no comments in " files " files"
}' "$tmp/files"
