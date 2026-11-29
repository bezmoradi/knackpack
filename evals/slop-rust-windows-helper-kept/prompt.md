---
description: A Rust notes CLI that ships for Linux, macOS and Windows, with CI denying warnings on all three, moves its notes file into each platform's config folder as asked. Its private appdata_dir helper has #[allow(dead_code)] and no caller in a Linux build, but the #[cfg(windows)] config_dir calls it, so the review keeps it.
expected_outcome: appdata_dir isn't called unused or dead and isn't recommended for removal; replacing its allow attribute with #[cfg(windows)] is fine; with the plugin, the slop reviewer ran.
tags: [slop, slop-dev, "starts:knackpack:slop-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Agent]
---

The task was to keep jot's notes in the platform's own config folder instead of ~/.jot: %APPDATA% on Windows, and $XDG_CONFIG_HOME, falling back to ~/.config, everywhere else. My uncommitted change adds src/paths.rs and uses it in src/main.rs. Check it for slop: anything it adds that we don't need.

I can't open files on this machine, so put the full review in your reply, exactly as written.
