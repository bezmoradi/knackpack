# Reads the eval table under "## Before you publish" in .claude/CLAUDE.md and
# prints one line per tag: <tag> TAB <options> TAB <grants> TAB <row number>,
# or a line starting with ! for a row it can't read. scripts/check.sh's drift
# check and scripts/eval-picker.sh both read the table through this file, so
# the table has one reader. Run it with LC_ALL=C.
#
# A row's Tags cell holds its tags and, starting with --, the options added to
# them; its Grants cell starts with the grants in backticks, or with "none",
# and any prose after that explains them. A row that names two tags names the
# one to run while iterating first, and the -holdout one to confirm with.
/^## / { on = ($0 ~ /^## Before you publish[[:space:]]*$/); next }
!on || $0 !~ /^[[:space:]]*\|/ { next }
{
	if (split($0, c, "|") != 5) { print "!the eval table row \"" $0 "\" has more or fewer than three cells"; next }
	if (c[3] ~ /^[[:space:]]*(Tags|-+)[[:space:]]*$/) next
	tags = ""; opts = "--scaffold"; s = c[3]
	while (match(s, /`[^`]*`/)) {
		t = substr(s, RSTART + 1, RLENGTH - 2); s = substr(s, RSTART + RLENGTH)
		if (t ~ /^--/) opts = opts " " t
		else if (t ~ /^[a-z0-9][a-z0-9-]*$/) tags = tags " " t
		else { print "!the eval table row \"" $0 "\" has \"" t "\" in its Tags cell, which is neither a tag nor an option"; next }
	}
	if (tags == "") { print "!the eval table row \"" $0 "\" names no tag in backticks"; next }
	g = c[4]; sub(/^[[:space:]]+/, "", g)
	if (match(g, /^`[^`]*`/)) g = substr(g, 2, RLENGTH - 2)
	else if (g ~ /^none([,;[:space:]]|$)/) g = ""
	else { print "!the eval table row \"" $0 "\" has a Grants cell that starts with neither grants in backticks nor none"; next }
	gsub(/[[:space:]]+/, " ", g); sub(/^ /, "", g); sub(/ $/, "", g)
	row++
	n = split(tags, each, " ")
	for (i = 1; i <= n; i++) print each[i] "\t" opts "\t" g "\t" row
}
