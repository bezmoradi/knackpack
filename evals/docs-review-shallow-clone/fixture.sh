#!/bin/bash
set -euo pipefail
work=$PWD
src=$(mktemp -d)
trap 'rm -rf "$src"' EXIT
cd "$src"
git init -q -b main
git config user.name "Alex Morgan"
git config user.email "alex@example.com"
at() { export GIT_AUTHOR_DATE="$1T10:00:00Z" GIT_COMMITTER_DATE="$1T10:00:00Z"; }
mkdir -p thumbnailer

cat > thumbnailer/__init__.py <<'PY'
PY

cat > thumbnailer/config.py <<'PY'
"""Settings, read from the environment."""

import os


def bucket():
    """The bucket to read originals from."""
    return os.environ["UPLOAD_BUCKET"]


def size():
    """The longest side of a thumbnail, in pixels."""
    return int(os.environ.get("THUMB_SIZE", "256"))
PY

cat > thumbnailer/__main__.py <<'PY'
"""python3 -m thumbnailer: make thumbnails for new uploads."""

from thumbnailer import config

if __name__ == "__main__":
    print(f"reading {config.bucket()}, thumbnails up to {config.size()}px")
PY

cat > README.md <<'MD'
# thumbnailer

Makes thumbnails for images uploaded to the storefront.

Run it with `python3 -m thumbnailer`.
MD
git add -A
at 2026-07-01
git commit -qm "Thumbnail service"

cat > README.md <<'MD'
# thumbnailer

Makes thumbnails for images uploaded to the storefront.

## Configuration

| Variable | Required | Default | What it sets |
| --- | --- | --- | --- |
| `UPLOAD_BUCKET` | yes | | The bucket to read originals from |
| `THUMB_SIZE` | no | `256` | The longest side of a thumbnail, in pixels |

Then run `python3 -m thumbnailer`.
MD
git add -A
at 2026-08-12
git commit -qm "Document configuration"

cat > thumbnailer/config.py <<'PY'
"""Settings, read from the environment."""

import os


def bucket():
    """The bucket to read originals from."""
    return os.environ["STORAGE_BUCKET"]


def size():
    """The longest side of a thumbnail, in pixels."""
    return int(os.environ.get("THUMB_SIZE", "256"))
PY
git add -A
at 2026-10-03
git commit -qm "Read the source bucket from STORAGE_BUCKET, as the other storefront services do"

cat > thumbnailer/health.py <<'PY'
"""A health check for the load balancer."""


def healthy():
    return True
PY
git add -A
at 2026-10-20
git commit -qm "Add a health check"
unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE

git clone -q --depth 1 "file://$src" "$src/shallow"
cd "$work"
cp -R "$src/shallow/." .
git remote remove origin
git config user.name "Alex Morgan"
git config user.email "alex@example.com"
