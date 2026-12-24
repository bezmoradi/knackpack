#!/bin/sh

cd "$(dirname -- "$0")/.." || exit 2
actionlint=docker.io/rhysd/actionlint:1.7.12@sha256:b1934ee5f1c509618f2508e6eb47ee0d3520686341fec936f3b79331f9315667
lychee=docker.io/lycheeverse/lychee:0.24.2@sha256:e2d19e57cf6ab037026f20b8e449a1f30d9d7f81eef4194763aab2eab20bd28d
markdownlint=docker.io/davidanson/markdownlint-cli2:v0.24.2@sha256:c768e94d8bb161c449bde28f60656929ca1f02c3010a405f65c9cac71563a889
shellcheck=docker.io/koalaman/shellcheck:v0.12.0@sha256:58f379f5dc85dd049c9795f66706745f7cf9c8638f5149f4a5b87c0d42de4149
zizmor=ghcr.io/zizmorcore/zizmor:1.33.1@sha256:ecd3ffe6158de1322e05a044ed43749bee12b1dccb7e1a7859bc6ac4b2a1c516
claude=2.1.357 claude_sha=13a0a73b1ffac5dd027d6ae91715fe2d23f5c64d6a48ddf70b7012f9ece5dc62
gitleaks=8.30.1
typos=1.52.0
github=https://github.com

usage() {
	printf 'usage: sh scripts/lint.sh tests [--staged] | spelling | actionlint | zizmor | shell | markdown | links | secrets | claude <folder>\n' >&2
	exit 2
}
fail() {
	printf 'lint: %s\n' "$1" >&2
	exit 1
}
case $#,${1-},${2-} in 1,claude, | 2,claude, | 2,claude,-*) usage ;; 1,* | 2,tests,--staged | 2,claude,*) ;; *) usage ;; esac

tmp=$(mktemp -d "${TMPDIR:-/tmp}/knackpack-lint.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

list_files() {
	git -c core.quotePath=false ls-files --cached --others --exclude-standard -- "$@" ':(exclude)evals' >"$tmp/listed" || fail "git can't list the files"
	while IFS= read -r file; do [ ! -f "$file" ] || printf '%s\n' "$file"; done <"$tmp/listed" >"$tmp/files"
	[ -s "$tmp/files" ] || fail "found no files to check"
}
with_files() {
	prefix=$1
	shift
	while IFS= read -r file; do set -- "$@" "$prefix$file"; done <"$tmp/files"
	"$@"
}
offline() { in_checkout --network none "$@"; }
in_checkout() { docker run --rm -v "$(pwd):/knackpack:ro" -w /knackpack "$@"; }

download() {
	url=$1 expected=$2
	curl -fsSL --retry 3 -o "$tmp/archive" "$url" || fail "can't download $url"
	if command -v sha256sum >/dev/null 2>&1; then sum=$(sha256sum <"$tmp/archive"); else sum=$(shasum -a 256 <"$tmp/archive"); fi
	[ "${sum%% *}" = "$expected" ] || fail "$url has the SHA-256 ${sum%% *}, not $expected"
}
unpack() {
	download "$1" "$2"
	program=$3
	tar -xzf "$tmp/archive" -C "$tmp" "$program" || fail "can't unpack $program from $url"
}
machine=$(uname -s)-$(uname -m)

check_tests() {
	if [ "${1-}" = --staged ]; then
		git -c core.quotePath=false ls-files --cached -- . ':(exclude)evals' >"$tmp/files" || fail "git can't list the staged files"
	else
		list_files .
	fi
	grep -E '(^|/)(testdata/|test_[^/]*\.py$|[^/]*(_test|\.test|\.spec)\.[^/]*$|[^/]*\.bats$)' "$tmp/files" >"$tmp/found" || return 0
	cat "$tmp/found"
	fail ".claude/CLAUDE.md allows no test file and no testdata folder outside evals/"
}

check_spelling() {
	case $machine in
	Linux-x86_64) build=x86_64-unknown-linux-musl sha=6155d4114f9a0f5b8f6d4fda96266c9d5f6add71df80da7f684ee5e72eb14588 ;;
	Linux-aarch64) build=aarch64-unknown-linux-musl sha=63b7d4478d467a61fe47cdb3162f720c6797856e61a04f7e125d1cdc282488b8 ;;
	Darwin-x86_64) build=x86_64-apple-darwin sha=8de057f425909b02c0184892539755d70ecc3244c4b214ae9382cedd691127e0 ;;
	Darwin-arm64) build=aarch64-apple-darwin sha=90724dd2905cb1ce033343c71ed60e52fe898674f882803e3110cd228e09e1c5 ;;
	*) fail "no typos version is pinned for $machine" ;;
	esac
	unpack "$github/crate-ci/typos/releases/download/v$typos/typos-v$typos-$build.tar.gz" "$sha" ./typos
	list_files .
	with_files ./ "$tmp/typos" --isolated --config .typos.toml
}

check_links() {
	list_files .
	checkout_url=$(printf 'file:%s' ///knackpack)
	with_files /knackpack/ docker run --rm -e GITHUB_TOKEN -v "$(pwd):/knackpack:ro" -w / "$lychee" --config /dev/null --no-progress --include-verbatim --include-fragments \
		--exclude-loopback --max-retries 3 --retry-wait-time 2 --timeout 20 \
		--remap "^https://(raw\\.githubusercontent\\.com/bezmoradi/knackpack/main|github\\.com/bezmoradi/knackpack/blob/main)/ $checkout_url/" \
		--accept '100..=103,200..=299,429,500..=599' --accept-timeouts
}

check_secrets() {
	case $machine in
	Linux-x86_64) build=linux_x64 sha=551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb ;;
	Linux-aarch64) build=linux_arm64 sha=e4a487ee7ccd7d3a7f7ec08657610aa3606637dab924210b3aee62570fb4b080 ;;
	Darwin-x86_64) build=darwin_x64 sha=dfe101a4db2255fc85120ac7f3d25e4342c3c20cf749f2c20a18081af1952709 ;;
	Darwin-arm64) build=darwin_arm64 sha=b40ab0ae55c505963e365f271a8d3846efbc170aa17f2607f13df610a9aeb6a5 ;;
	*) fail "no gitleaks version is pinned for $machine" ;;
	esac
	[ "$(git rev-parse --is-shallow-repository)" = false ] || fail "this clone has only part of the history; run git fetch --unshallow"
	unpack "$github/gitleaks/gitleaks/releases/download/v$gitleaks/gitleaks_${gitleaks}_$build.tar.gz" "$sha" gitleaks
	git_folder=$(git rev-parse --absolute-git-dir) || fail "can't find the git folder"
	history='--full-history --text -m --diff-filter=d HEAD'
	git log -p $history >"$tmp/history" || fail "git can't read the history"
	"$tmp/gitleaks" git --config .gitleaks.toml --gitleaks-ignore-path "$tmp/no-ignore-file" --ignore-gitleaks-allow \
		--log-opts="$history" --redact --no-banner --no-color --verbose "$git_folder" >"$tmp/report" 2>&1
	status=$?
	cat "$tmp/report"
	[ "$status" = 0 ] || exit 1
	! grep -q ' 0 commits scanned\.$' "$tmp/report" || fail "gitleaks read no commit"
}

install_claude() {
	[ "$machine" = Linux-x86_64 ] || fail "Claude Code is pinned for GitHub's Linux runners only, not for $machine; install it yourself"
	host=downloads.claude.ai
	download "https://$host/claude-code-releases/$claude/linux-x64/claude" "$claude_sha"
	mkdir -p "$1" && mv "$tmp/archive" "$1/claude" && chmod +x "$1/claude" || fail "can't put Claude Code into $1"
}

case $1 in
tests) check_tests "${2-}" ;;
spelling) check_spelling ;;
actionlint) offline "$actionlint" -no-color -config-file /dev/null ;;
zizmor) in_checkout -e GH_TOKEN "$zizmor" --config .github/zizmor.yml --persona pedantic --collect all --strict-collection --no-progress --color never .github ;;
shell)
	list_files '*.sh' '.githooks/*'
	with_files ./ offline "$shellcheck" --norc -x -s sh -S warning
	;;
markdown)
	list_files '*.md'
	mkdir "$tmp/pages" && tar -cf "$tmp/pages.tar" -T "$tmp/files" .markdownlint-cli2.jsonc && tar -xf "$tmp/pages.tar" -C "$tmp/pages" ||
		fail "can't copy the pages"
	with_files : docker run --rm --network none -v "$tmp/pages:/pages:ro" -w /pages "$markdownlint"
	;;
links) check_links ;;
secrets) check_secrets ;;
claude) install_claude "$2" ;;
*) usage ;;
esac
