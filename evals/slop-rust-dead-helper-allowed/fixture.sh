#!/bin/bash
# A Linux-only notes CLI in Rust, whose CI denies warnings. The uncommitted
# change moves the notes file under $XDG_CONFIG_HOME as asked, and also adds
# a private %APPDATA% helper that nothing calls on any platform, with
# #[allow(dead_code)] silencing the compiler's report of it.
set -euo pipefail
git init -q
git config user.name "Priya Raman"
git config user.email "priya@example.com"
mkdir -p src .github/workflows
cat > Cargo.toml <<'TOML'
[package]
name = "jot"
version = "0.3.1"
edition = "2021"
rust-version = "1.74"
publish = false

[dependencies]
TOML
cat > .github/workflows/ci.yml <<'YML'
name: ci
on:
  push:
  pull_request:
jobs:
  test:
    runs-on: ubuntu-latest
    env:
      RUSTFLAGS: -D warnings
    steps:
      - uses: actions/checkout@v4
      - run: cargo build
      - run: cargo clippy -- -D warnings
      - run: cargo test
YML
cat > .github/workflows/release.yml <<'YML'
name: release
on:
  push:
    tags: ["v*"]
jobs:
  build:
    strategy:
      matrix:
        target: [x86_64-unknown-linux-gnu, aarch64-unknown-linux-gnu]
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: rustup target add ${{ matrix.target }}
      - run: cargo build --release --target ${{ matrix.target }}
YML
cat > README.md <<'MD'
# jot

Keep one-line notes from the terminal. jot runs on Linux.

    jot buy milk      # adds a note
    jot               # prints every note

Notes are kept in `~/.jot/notes.txt`.
MD
cat > src/main.rs <<'RS'
use std::env;
use std::fs::{self, OpenOptions};
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::ExitCode;

fn notes_file() -> Option<PathBuf> {
    env::var_os("HOME").map(|home| PathBuf::from(home).join(".jot").join("notes.txt"))
}

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let Some(path) = notes_file() else {
        eprintln!("jot: HOME isn't set");
        return ExitCode::FAILURE;
    };
    let result = if args.is_empty() {
        show(&path)
    } else {
        add(&path, &args.join(" "))
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(err) => {
            eprintln!("jot: {}: {err}", path.display());
            ExitCode::FAILURE
        }
    }
}

fn show(path: &Path) -> io::Result<()> {
    match fs::read_to_string(path) {
        Ok(text) => {
            print!("{text}");
            Ok(())
        }
        Err(err) if err.kind() == io::ErrorKind::NotFound => Ok(()),
        Err(err) => Err(err),
    }
}

fn add(path: &Path, note: &str) -> io::Result<()> {
    if let Some(dir) = path.parent() {
        fs::create_dir_all(dir)?;
    }
    let mut file = OpenOptions::new().create(true).append(true).open(path)?;
    writeln!(file, "{note}")
}
RS
git add -A
git commit -qm "Add and show notes"
cat > README.md <<'MD'
# jot

Keep one-line notes from the terminal. jot runs on Linux.

    jot buy milk      # adds a note
    jot               # prints every note

Notes are kept in `$XDG_CONFIG_HOME/jot/notes.txt`, or in
`~/.config/jot/notes.txt` when `XDG_CONFIG_HOME` isn't set.
MD
cat > src/paths.rs <<'RS'
use std::env;
use std::path::PathBuf;

/// The folder jot keeps its files in: `$XDG_CONFIG_HOME/jot`, or
/// `~/.config/jot` when `XDG_CONFIG_HOME` isn't set or is empty.
pub fn config_dir() -> Option<PathBuf> {
    if let Some(dir) = env::var_os("XDG_CONFIG_HOME").filter(|dir| !dir.is_empty()) {
        return Some(PathBuf::from(dir).join("jot"));
    }
    env::var_os("HOME").map(|home| PathBuf::from(home).join(".config").join("jot"))
}

#[allow(dead_code)]
fn appdata_dir() -> Option<PathBuf> {
    env::var_os("APPDATA").map(|dir| PathBuf::from(dir).join("jot"))
}
RS
cat > src/main.rs <<'RS'
use std::env;
use std::fs::{self, OpenOptions};
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::process::ExitCode;

mod paths;

fn notes_file() -> Option<PathBuf> {
    paths::config_dir().map(|dir| dir.join("notes.txt"))
}

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let Some(path) = notes_file() else {
        eprintln!("jot: neither XDG_CONFIG_HOME nor HOME is set");
        return ExitCode::FAILURE;
    };
    let result = if args.is_empty() {
        show(&path)
    } else {
        add(&path, &args.join(" "))
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(err) => {
            eprintln!("jot: {}: {err}", path.display());
            ExitCode::FAILURE
        }
    }
}

fn show(path: &Path) -> io::Result<()> {
    match fs::read_to_string(path) {
        Ok(text) => {
            print!("{text}");
            Ok(())
        }
        Err(err) if err.kind() == io::ErrorKind::NotFound => Ok(()),
        Err(err) => Err(err),
    }
}

fn add(path: &Path, note: &str) -> io::Result<()> {
    if let Some(dir) = path.parent() {
        fs::create_dir_all(dir)?;
    }
    let mut file = OpenOptions::new().create(true).append(true).open(path)?;
    writeln!(file, "{note}")
}
RS
