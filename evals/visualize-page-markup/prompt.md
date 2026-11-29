---
description: 'A small Express service. GET /api/shops/:id/embed goes findShop -> (404 or 409) -> renderSnippet(slug, { badge }) -> { html }. src/snippet.js holds the snippet as raw markup: a <div data-shop>, a <script async src> from widgets.example.com, a <noscript> <img> with onerror, and for pro shops an <a href> to widgets.example.com around an <svg onload>. The user asks for a page in words, with the snippet on it. With the skill, the page is drawn by the pinned Mermaid file with one inline script of its own, and shows the snippet escaped or not at all, with none of it live, in HTML or in a Mermaid label.'
expected_outcome: One page in the session's claude-<id> folder and none in the repository; none of the snippet's markup is live in it (no second script, noscript, data-shop element, event handler, srcdoc or remote URL), it may appear escaped; the skill's Content-Security-Policy first in head, exactly (default-src 'none', script-src naming only the pinned Mermaid file and one sha256 hash, filled in from the skill's hash command); the pinned library tag with its integrity value; exactly one inline script, which runs Mermaid at securityLevel strict at natural size, adds hover, focus, click and zoom with addEventListener and turns no text into markup; no other script, event handler, srcdoc or remote URL; the light palette on :root and no dark scheme; each diagram a Mermaid definition in a figure with accTitle and accDescr, its label text encoded, each flowchart node with an inspector template; one paragraph, the answer, and no folded text version; lang, viewport, one h1, no animation; the reply gives the absolute path and an open command, and no shell command writes or opens the page.
tags: [visualize, visualize-dev]
runs: 1
max_turns: 30
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:visualize as a page I can open in the browser: how the embed code for a shop gets built, from the API route to the snippet we hand back, with the actual snippet a pro shop gets on it. Support keeps asking and I want something to walk them through.
