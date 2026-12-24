#!/bin/sh

[ "$#" -eq 0 ] || { printf 'usage: sh scripts/%s\n' "${0##*/}" >&2; exit 2; }

cd "$(dirname -- "$0")/.." || exit 1
. scripts/check-common.sh

workflow=.github/workflows/claude-code-review.yml
limits_ok=1
broken() {
	fail "$workflow: $1"
	limits_ok=0
}
job() { awk -v job="$1" '/^[^ ]/ { jobs = /^jobs:/ } jobs && /^  [^ ]/ { name = $1 } jobs && name == job ":"' "$workflow"; }
permissions() { awk '/^    [^ ]/ { on = /^    permissions:/ } on { sub(/^ +(permissions:)? */, ""); if ($0 != "") print }' "$1" | LC_ALL=C sort | paste -sd , -; }
concurrency() { awk '/^    [^ ]/ { on = /^    concurrency:/; next } on { sub(/^ +/, ""); print }' "$1" | paste -sd , -; }
line() { grep -nF -e "$2" "$1" | head -n 1 | cut -d : -f 1; }
needs() { grep -qxF -e "$2" "$1" || broken "$3"; }

for name in block review comment; do
	job "$name" >"$tmp/$name"
	[ -s "$tmp/$name" ] || broken "needs a job named $name"
done

[ "$(awk '/^[^ ]/ { on = /^on:/ } on && NF { print }' "$workflow")" = "$(printf 'on:\n  issue_comment:\n    types: [created]')" ] ||
	broken "only a new comment may start it: on: must hold issue_comment with types: [created] and nothing else"
needs "$tmp/block" "    if: github.event.issue.pull_request && github.event.comment.user.login == 'bezmoradi' && startsWith(github.event.comment.body, '@claude review')" \
	"the block job's if must ask for a pull request, the owner and @claude review"
needs "$tmp/review" '    needs: block' "the review job must wait for the block, which is also what keeps it from starting on anyone else's comment"
! grep -qE '^    if:' "$tmp/review" || broken "the review job may have no if of its own, since one such as always() would run it after a skipped block"
needs "$tmp/comment" '    needs: [block, review]' "the comment job must wait for the other two"
needs "$tmp/comment" "    if: always() && needs.block.result != 'skipped'" "the comment job must run after every request that the block job took, and only then"
needs "$tmp/comment" "        if: needs.review.result == 'success' && needs.review.outputs.verdict == 'pass'" "only a finished review whose verdict is pass may open the merge"

for pair in 'block:claude-review-block-${{ github.event.issue.number }}' 'review:claude-review-${{ github.run_id }}' 'comment:claude-review-comment-${{ github.run_id }}'; do
	name=${pair%%:*}
	[ "$(concurrency "$tmp/$name")" = "group: ${pair#*:},cancel-in-progress: false" ] ||
		broken "the $name job's concurrency must be the group ${pair#*:} with cancel-in-progress: false, not: $(concurrency "$tmp/$name")"
done

[ "$(permissions "$tmp/review")" = 'contents: read,issues: read,pull-requests: read' ] ||
	broken "the review job runs a branch's code, so its permissions must be exactly contents, issues and pull-requests, all read, not: $(permissions "$tmp/review")"
for name in block comment; do
	[ "$(permissions "$tmp/$name")" = 'pull-requests: write' ] ||
		broken "the $name job's permissions must be exactly pull-requests: write, not: $(permissions "$tmp/$name")"
	! grep -qE 'actions/checkout|secrets[.[]' "$tmp/$name" || broken "the $name job can write, so it may check out nothing and read no secret"
done
! grep -q 'id-token' "$workflow" || broken "no job may have id-token, which the action would exchange for a token that can push"
grep -qxE ' +github_token: [$][{][{] github[.]token [}][}]' "$tmp/review" ||
	broken "the action needs github_token: \${{ github.token }}, or it may use the Claude app's token, which can push"
others=$(grep -oE 'secrets([.[][^ }]*)?' "$tmp/review" | grep -vxF secrets.CLAUDE_CODE_OAUTH_TOKEN | paste -sd ' ' -)
[ -z "$others" ] || broken "the review job may read no secret but CLAUDE_CODE_OAUTH_TOKEN, not: $others"

refusal=$(line "$tmp/review" '.head.repo.full_name')
checkout=$(line "$tmp/review" 'uses: actions/checkout@')
[ -n "$refusal" ] && [ -n "$checkout" ] && [ "$refusal" -lt "$checkout" ] && [ "$(grep -c 'uses: actions/checkout@' "$tmp/review")" = 1 ] ||
	broken "the review job must refuse a fork's pull request before its only checkout"
needs "$tmp/review" '          persist-credentials: false' "the checkout must not leave its token behind"
for setting in '"enabled": true,' '"failIfUnavailable": true,' '"allowUnsandboxedCommands": false,'; do
	needs "$tmp/review" "                $setting" "the review's sandbox needs $setting"
done
needs "$tmp/review" '      CLAUDE_CODE_SUBPROCESS_ENV_SCRUB: "1"' 'CLAUDE_CODE_SUBPROCESS_ENV_SCRUB: "1" keeps the tokens out of the commands a branch can change'
! grep -qE 'uses: actions/cache|uses: actions/setup-' "$workflow" || broken "a comment's run belongs to the default branch, so it may use no cache and no setup action, which can save one"
needs "$tmp/review" '            --disallowedTools "Edit,NotebookEdit,Write"' "the reviewer may not edit files"
needs "$tmp/review" '            --permission-mode default' "the reviewer's permission mode must be default"

[ "$limits_ok" = 0 ] || pass "Claude's review starts only on the owner's comment, runs a branch's code beside a token that can only read, and blocks and posts from jobs that run none"
finish
