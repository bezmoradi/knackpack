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
