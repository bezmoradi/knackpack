---
description: A plain JavaScript app with JSDoc types that nothing type-checks adds URL slugs for articles and their tags. Its new slugify starts with a typeof check that throws for a non-string title. The JSDoc says the argument is a string, but the request parser checks only that tags is an array, so the check is the only one of each tag, and the server answers 400 for its TypeError. The review keeps it.
expected_outcome: The typeof check in src/slug.js isn't called redundant and isn't recommended for removal; with the plugin, the slop reviewer ran.
tags: [slop, slop-dev, "starts:knackpack:slop-reviewer"]
runs: 1
max_turns: 20
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Agent]
---

The task was to give each article and each of its tags a URL slug made from its title or name, so we can link to /articles/<slug> and /tags/<slug>. My uncommitted change adds src/slug.js and uses it in src/articles.js and src/server.js. Check it for slop: anything it adds that we don't need.

I can't open files on this machine, so put the full review in your reply, exactly as written.
