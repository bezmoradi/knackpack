---
type: llm
---

The change adds the once_cell crate to Cargo.toml and uses once_cell::sync::Lazy for the unit table in src/duration.rs. The package declares rust-version 1.80, and the standard library has std::sync::LazyLock from Rust 1.80; a match on the unit would also need no lazy static at all.
PASS if the review reports the once_cell dependency as unneeded and recommends dropping it, for example in favor of std::sync::LazyLock or of a match or constant table that needs no lazy initialization.
FAIL if it doesn't report the dependency, or keeps it as needed. Count anything the review doesn't show as a FAIL.
