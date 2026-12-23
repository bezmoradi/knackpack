#!/bin/sh

set -eu
dest=${1:?usage: install.sh <dir>}
here=$(cd "$(dirname -- "$0")" && pwd)
mkdir -p "$dest/bin" "$dest/download"

fetch() {
	archive=$dest/download/${1##*/}
	curl -fsSL --retry 3 -o "$archive" "$1"
	printf '%s  %s\n' "$2" "$archive" | sha256sum -c - >/dev/null
	tar -xzOf "$archive" "$3" >"$dest/bin/${3##*/}"
	chmod 755 "$dest/bin/${3##*/}"
}
fetch https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz \
	8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8 actionlint
fetch https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz \
	551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb gitleaks
fetch https://github.com/lycheeverse/lychee/releases/download/lychee-v0.24.2/lychee-x86_64-unknown-linux-musl.tar.gz \
	73657a111819a30c47c08352896796f23d64e4eb2b3ed39b6d32149241566fc5 lychee-x86_64-unknown-linux-musl/lychee

python3 -m venv "$dest/python"
"$dest/python/bin/pip" install --quiet --disable-pip-version-check \
	--require-hashes --only-binary :all: --no-deps -r "$here/requirements.txt"
for tool in codespell shellcheck zizmor; do ln -s "$dest/python/bin/$tool" "$dest/bin/$tool"; done

mkdir -p "$dest/node"
cp "$here/package.json" "$here/package-lock.json" "$dest/node/"
npm ci --prefix "$dest/node" --ignore-scripts --no-audit --no-fund --silent
ln -s "$dest/node/node_modules/.bin/markdownlint-cli2" "$dest/bin/markdownlint-cli2"

rm -rf "$dest/download"
