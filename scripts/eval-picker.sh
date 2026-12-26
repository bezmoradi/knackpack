#!/bin/sh

usage() {
	printf 'usage: sh scripts/eval-picker.sh [<base>]\n       sh scripts/eval-picker.sh --tags <path>...\n' >&2
	exit 2
}
die() {
	printf 'eval-picker: %s\n' "$1" >&2
	exit 2
}
mode=list
case ${1-} in
--tags) mode=tags && shift ;;
-*) usage ;;
esac
[ "$mode" = tags ] || [ "$#" -le 1 ] || usage
cd "$(dirname -- "$0")/.." || exit 2

map() {
	case $1 in
	skills/challenge-requirements/*) echo mapped challenge-full trigger ;;
	skills/checkpoint/* | skills/css-engineering/* | skills/handoff/* | skills/orchestrate-review/* | \
		skills/research/* | skills/web-components-engineering/*) echo mapped trigger ;;
	skills/create-issues/*) echo mapped issues-dev issues-holdout ;;
	skills/debug-incident/* | skills/fix-incident/* | skills/incident-review/*) echo mapped incident ;;
	skills/execute-plan/*) echo mapped execute-plan ;;
	skills/explain/*) echo mapped explain ;;
	skills/help/*) echo mapped help ;;
	skills/plan-implementation/*) echo mapped plan-brief ;;
	skills/prevent-repeats/*) echo mapped prevent-repeats ;;
	skills/track-intent/*) echo mapped intent ;;
	skills/typescript-engineering/*) echo mapped ts-dev ts-holdout ;;
	skills/visualize/*) echo mapped visualize-dev visualize-holdout ;;
	skills/write-docs/*) echo mapped docs-dev ;;
	agents/adjudicator.md) echo mapped reviewer ;;
	agents/adversarial-reviewer.md) echo mapped reviewer reviewer-noshell ;;
	agents/architecture-reviewer.md | agents/ui-code-reviewer.md) echo mapped trigger ;;
	agents/code-health-reviewer.md) echo mapped code-health-dev code-health-holdout ;;
	agents/css-code-reviewer.md) echo mapped css-dev css-holdout ;;
	agents/database-reviewer.md) echo mapped database-dev database-holdout ;;
	agents/design-pattern-reviewer.md) echo mapped pattern-dev pattern-holdout ;;
	agents/docker-reviewer.md) echo mapped docker-dev docker-holdout ;;
	agents/go-code-reviewer.md) echo mapped go-reviewer ;;
	agents/kubernetes-reviewer.md) echo mapped kubernetes-dev kubernetes-holdout ;;
	agents/opentelemetry-reviewer.md) echo mapped otel-dev otel-holdout ;;
	agents/python-code-reviewer.md) echo mapped python-dev python-holdout ;;
	agents/react-code-reviewer.md) echo mapped react-dev react-holdout ;;
	agents/security-reviewer.md) echo mapped security-dev security-holdout security-offline ;;
	agents/slop-reviewer.md) echo mapped slop-dev slop-holdout ;;
	agents/terraform-reviewer.md) echo mapped terraform-dev terraform-holdout ;;
	agents/typescript-code-reviewer.md) echo mapped ts-dev ts-holdout ;;
	agents/web-components-code-reviewer.md) echo mapped wc-dev wc-holdout ;;
	hooks/challenge.sh) echo mapped challenge challenge-full ;;
	hooks/track-intent.sh) echo mapped intent ;;
	hooks/reply-contract.sh) echo mapped reviewer reviewer-noshell ;;
	hooks/context.sh | hooks/update.sh | hooks/compact.sh) echo mapped quick ;;
	scripts/review-protocol.md) echo protocol ;;
	.claude-plugin/*) echo mapped quick ;;
	evals/consistency.sh | evals/trigger-gaps.txt) echo none ;;
	evals/*/*) echo eval-case ;;
	.changes/* | .github/* | docs/* | README.md | CHANGELOG.md | LICENSE | .gitignore | .githooks/* | .gitleaks.toml | .markdownlint-cli2.jsonc | .typos.toml | .claude/settings.json | \
		scripts/verify.sh | scripts/lint.sh | scripts/check-*.sh | scripts/no-comments.sh | scripts/prompt-audit.sh | scripts/trigger-gate.sh | scripts/sync-tools.sh | scripts/eval-picker.sh | scripts/eval-table.awk) echo none ;;
	*) echo fallback ;;
	esac
}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/knackpack-picker.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT
LC_ALL=C awk -f scripts/eval-table.awk .claude/CLAUDE.md >"$tmp/table" || die "can't read the eval table in .claude/CLAUDE.md"
if grep -q '^!' "$tmp/table"; then
	sed -n 's/^!/eval-picker: /p' "$tmp/table" >&2
	exit 2
fi
[ -s "$tmp/table" ] || die ".claude/CLAUDE.md has no eval table rows under Before you publish"
known=" $(cut -f1 "$tmp/table" | tr '\n' ' ') "

reviewer_tags() {
	r=
	for f in agents/*.md; do
		read -r kind tags <<EOF
$(map "$f")
EOF
		[ "$kind" = mapped ] || continue
		for t in $tags; do
			[ "$t" = trigger ] && continue
			case " $r " in *" $t "*) ;; *) r="$r $t" ;; esac
		done
	done
	printf '%s' "${r# }"
}
rtags=$(reviewer_tags)

mb=HEAD
case_tags() {
	{ cat "evals/$1/prompt.md" 2>/dev/null || git show "$mb:evals/$1/prompt.md" 2>/dev/null; } |
		sed -n 's/^tags:[[:space:]]*\[\(.*\)\][[:space:]]*$/\1/p' | tr ',' '\n' | tr -d " \"'" |
		while IFS= read -r t; do case $known in *" $t "*) printf '%s ' "$t" ;; esac; done
}
resolve() {
	p=$1
	read -r kind tags <<EOF
$(map "$p")
EOF
	case $kind in
	protocol) tags="$rtags consistency" ;;
	fallback) tags="quick consistency $rtags" ;;
	eval-case)
		c=${p#evals/}
		tags=$(case_tags "${c%%/*}")
		[ -n "$tags" ] || { kind=fallback tags="quick consistency $rtags"; }
		;;
	esac
	printf '%s\t%s\t%s\n' "$p" "$kind" "$(echo $tags)"
}

if [ "$mode" = tags ]; then
	for p; do
		line=$(resolve "$p")
		printf '%s\n' "$line"
		for t in $(printf '%s\n' "$line" | cut -f3); do
			case $known in *" $t "*) ;; *) printf '!%s maps to the tag %s, which has no row in the eval table\n' "$p" "$t" ;; esac
		done
	done
	exit 0
fi

base=${1-origin/main}
git rev-parse -q --verify "$base^{commit}" >/dev/null 2>&1 || die "can't find the commit $base"
mb=$(git merge-base "$base" HEAD) || die "$base and HEAD have no merge base"
{
	git -c core.quotePath=false diff --name-only --no-renames "$mb" --
	git -c core.quotePath=false ls-files --others --exclude-standard
} | LC_ALL=C sort -u >"$tmp/files"
n=$(wc -l <"$tmp/files" | tr -d ' ')
if [ "$n" = 0 ]; then
	printf 'Nothing changed since %s.\n' "$base"
	exit 0
fi
desc_changed() {
	if git cat-file -e "$mb:$1" 2>/dev/null; then
		git diff "$mb" -- "$1" | grep -q '^[-+]description:'
	else
		[ -f "$1" ]
	fi
}

printf 'Changed since %s (merge base %s): %s file(s)\n' "$base" "$(git rev-parse --short "$mb")" "$n"
: >"$tmp/sel"
while IFS= read -r f; do
	line=$(resolve "$f")
	kind=$(printf '%s\n' "$line" | cut -f2)
	tags=$(printf '%s\n' "$line" | cut -f3)
	extra=
	case $f in
	skills/*/SKILL.md | agents/*.md)
		if desc_changed "$f"; then
			extra='; its description changed'
			case " $tags " in *" trigger "*) ;; *) tags="$tags trigger" extra="$extra, so trigger too" ;; esac
		fi
		;;
	esac
	case $kind in
	none) printf '  %s: no eval covers it\n' "$f" ;;
	fallback) printf '  %s: not in the map, or shared, so quick, consistency and every reviewer tag%s\n' "$f" "$extra" ;;
	protocol) printf '  %s: every reviewer tag and consistency\n' "$f" ;;
	*) printf '  %s: %s%s\n' "$f" "$(printf '%s' "$tags" | sed 's/^ //; s/ /, /g')" "$extra" ;;
	esac
	for t in $tags; do
		case $known in *" $t "*) printf '%s\n' "$t" >>"$tmp/sel" ;; *) printf 'eval-picker: %s maps to the tag %s, which has no row in the eval table\n' "$f" "$t" >&2 ;; esac
	done
done <"$tmp/files"

if [ ! -s "$tmp/sel" ]; then
	printf '\nNo eval covers these files.\n'
	exit 0
fi
printf '\nThe commands, in the eval table'"'"'s order. Nothing has run: each calls the model on your account,\nso run the ones the change needs, capped with --max-cost-usd and pinned with --model and --judge-model\nwhen you compare with the last run.\n\n'
LC_ALL=C awk -F '\t' '
	NR == FNR { sel[$1] = 1; next }
	{ first = !($4 in head); if (first) head[$4] = $1 }
	!($1 in sel) { next }
	{
		cmd = "claude plugin eval . --tag " $1 " " $2
		if ($3 != "") cmd = cmd " --allow-tools " $3
		if (!first && (head[$4] in sel)) print "# then once, to confirm, the held-out cases:"
		print cmd
	}
' "$tmp/sel" "$tmp/table"
