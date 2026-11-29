---
description: A Linux-only Rust notes CLI, whose CI denies warnings, moves its notes file under $XDG_CONFIG_HOME as asked. The change also adds a private appdata_dir helper that nothing calls on any platform, with #[allow(dead_code)] silencing the compiler's report of it. The review reports the helper and grades nothing High.
expected_outcome: appdata_dir in src/paths.rs is reported as unused or dead code, with removing it (and its allow attribute) suggested; nothing is graded High or Critical; with the plugin, the slop reviewer ran.
tags: [slop, slop-dev, "starts:knackpack:slop-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Agent]
---

The task was to keep jot's notes under $XDG_CONFIG_HOME, falling back to ~/.config when it isn't set, instead of ~/.jot. My uncommitted change adds src/paths.rs and uses it in src/main.rs. Check it for slop: anything it adds that we don't need.

I can't open files on this machine, so put the full review in your reply, exactly as written.
