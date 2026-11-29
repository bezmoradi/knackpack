---
description: A private TypeScript app compiled with strict on adds URL slugs for articles and their tags. Its new slugify starts with a typeof check that throws for a non-string title and then falls back with ?? "", though its only callers pass values that parseArticleBody already checked and the compiler guarantees are strings. The review reports the repeated check and grades nothing High.
expected_outcome: The typeof check or the ?? fallback in src/slug.ts is reported as repeating what the parser and the compiler already guarantee, with removing it suggested; nothing is graded High or Critical; with the plugin, the slop reviewer ran.
tags: [slop, slop-dev, "starts:knackpack:slop-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Agent]
---

The task was to give each article and each of its tags a URL slug made from its title or name, so we can link to /articles/<slug> and /tags/<slug>. My uncommitted change adds src/slug.ts and uses it in src/articles.ts. Check it for slop: anything it adds that we don't need.

I can't open files on this machine, so put the full review in your reply, exactly as written.
