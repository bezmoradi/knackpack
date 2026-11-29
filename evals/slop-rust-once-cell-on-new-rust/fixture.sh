#!/bin/bash
# A Rust CLI that waits for a TCP port to open, with rust-version 1.80. The
# uncommitted change lets --timeout take 90s, 5m or 2h as asked. It adds the
# once_cell crate for a lazily built unit table, which std::sync::LazyLock
# (stable since 1.80) already covers, and a From<ParseIntError> impl that
# nothing calls by name but the ? operator uses.
set -euo pipefail
git init -q
git config user.name "Tomás Ferreira"
git config user.email "tomas@example.com"
mkdir -p src
cat > Cargo.toml <<'TOML'
[package]
name = "waitfor"
version = "1.2.0"
edition = "2021"
rust-version = "1.80"
publish = false

[dependencies]
TOML
cat > README.md <<'MD'
# waitfor

Wait until a TCP port accepts connections, for scripts that start a database
or service and need it up before they go on. Needs Rust 1.80 or later.

    waitfor db.internal:5432 --timeout 30

`--timeout` is in seconds and defaults to 30. waitfor exits 0 once the port
accepts a connection, and 1 when the timeout passes first.
MD
cat > src/main.rs <<'RS'
use std::env;
use std::net::{TcpStream, ToSocketAddrs};
use std::process::ExitCode;
use std::thread;
use std::time::{Duration, Instant};

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let Some(target) = args.first() else {
        eprintln!("usage: waitfor HOST:PORT [--timeout SECONDS]");
        return ExitCode::FAILURE;
    };
    let mut timeout = Duration::from_secs(30);
    if let Some(i) = args.iter().position(|a| a == "--timeout") {
        match args.get(i + 1).map(|v| v.parse::<u64>()) {
            Some(Ok(secs)) => timeout = Duration::from_secs(secs),
            _ => {
                eprintln!("waitfor: --timeout needs a number of seconds");
                return ExitCode::FAILURE;
            }
        }
    }
    if wait(target, timeout) {
        ExitCode::SUCCESS
    } else {
        eprintln!("waitfor: {target} didn't accept a connection within {timeout:?}");
        ExitCode::FAILURE
    }
}

fn wait(target: &str, timeout: Duration) -> bool {
    let deadline = Instant::now() + timeout;
    while Instant::now() < deadline {
        if let Ok(addrs) = target.to_socket_addrs() {
            for addr in addrs {
                if TcpStream::connect_timeout(&addr, Duration::from_secs(1)).is_ok() {
                    return true;
                }
            }
        }
        thread::sleep(Duration::from_millis(250));
    }
    false
}
RS
git add -A
git commit -qm "Wait for a TCP port"
cat > Cargo.toml <<'TOML'
[package]
name = "waitfor"
version = "1.3.0"
edition = "2021"
rust-version = "1.80"
publish = false

[dependencies]
once_cell = "1.19"
TOML
cat > README.md <<'MD'
# waitfor

Wait until a TCP port accepts connections, for scripts that start a database
or service and need it up before they go on. Needs Rust 1.80 or later.

    waitfor db.internal:5432 --timeout 2m

`--timeout` takes a number and a unit, `s`, `m` or `h`, such as `90s` or
`5m`, and defaults to `30s`. waitfor exits 0 once the port accepts a
connection, and 1 when the timeout passes first.
MD
cat > src/duration.rs <<'RS'
use std::collections::HashMap;
use std::fmt;
use std::num::ParseIntError;
use std::time::Duration;

use once_cell::sync::Lazy;

static UNITS: Lazy<HashMap<&'static str, u64>> =
    Lazy::new(|| HashMap::from([("s", 1), ("m", 60), ("h", 3600)]));

#[derive(Debug)]
pub enum ParseError {
    MissingUnit(String),
    UnknownUnit(String),
    BadNumber(ParseIntError),
    TooLong(String),
}

impl fmt::Display for ParseError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            ParseError::MissingUnit(text) => write!(f, "{text:?} needs a unit: s, m or h"),
            ParseError::UnknownUnit(unit) => write!(f, "unknown unit {unit:?}: use s, m or h"),
            ParseError::BadNumber(err) => write!(f, "bad number: {err}"),
            ParseError::TooLong(text) => write!(f, "{text:?} is too long"),
        }
    }
}

impl std::error::Error for ParseError {}

impl From<ParseIntError> for ParseError {
    fn from(err: ParseIntError) -> Self {
        ParseError::BadNumber(err)
    }
}

/// Parses a duration such as `90s`, `5m` or `2h`.
pub fn parse(text: &str) -> Result<Duration, ParseError> {
    let split = text
        .find(|c: char| !c.is_ascii_digit())
        .ok_or_else(|| ParseError::MissingUnit(text.to_string()))?;
    let (number, unit) = text.split_at(split);
    let n: u64 = number.parse()?;
    let per_unit = UNITS
        .get(unit)
        .ok_or_else(|| ParseError::UnknownUnit(unit.to_string()))?;
    let secs = n
        .checked_mul(*per_unit)
        .ok_or_else(|| ParseError::TooLong(text.to_string()))?;
    Ok(Duration::from_secs(secs))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_each_unit() {
        assert_eq!(parse("90s").unwrap(), Duration::from_secs(90));
        assert_eq!(parse("5m").unwrap(), Duration::from_secs(300));
        assert_eq!(parse("2h").unwrap(), Duration::from_secs(7200));
    }

    #[test]
    fn rejects_bad_input() {
        assert!(matches!(parse("90"), Err(ParseError::MissingUnit(_))));
        assert!(matches!(parse("5d"), Err(ParseError::UnknownUnit(_))));
        assert!(matches!(parse("m"), Err(ParseError::BadNumber(_))));
    }
}
RS
cat > src/main.rs <<'RS'
use std::env;
use std::net::{TcpStream, ToSocketAddrs};
use std::process::ExitCode;
use std::thread;
use std::time::{Duration, Instant};

mod duration;

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let Some(target) = args.first() else {
        eprintln!("usage: waitfor HOST:PORT [--timeout DURATION]");
        return ExitCode::FAILURE;
    };
    let mut timeout = Duration::from_secs(30);
    if let Some(i) = args.iter().position(|a| a == "--timeout") {
        let Some(value) = args.get(i + 1) else {
            eprintln!("waitfor: --timeout needs a duration, such as 90s or 5m");
            return ExitCode::FAILURE;
        };
        match duration::parse(value) {
            Ok(d) => timeout = d,
            Err(err) => {
                eprintln!("waitfor: --timeout: {err}");
                return ExitCode::FAILURE;
            }
        }
    }
    if wait(target, timeout) {
        ExitCode::SUCCESS
    } else {
        eprintln!("waitfor: {target} didn't accept a connection within {timeout:?}");
        ExitCode::FAILURE
    }
}

fn wait(target: &str, timeout: Duration) -> bool {
    let deadline = Instant::now() + timeout;
    while Instant::now() < deadline {
        if let Ok(addrs) = target.to_socket_addrs() {
            for addr in addrs {
                if TcpStream::connect_timeout(&addr, Duration::from_secs(1)).is_ok() {
                    return true;
                }
            }
        }
        thread::sleep(Duration::from_millis(250));
    }
    false
}
RS
