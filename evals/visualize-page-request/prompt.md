---
description: The orders service plus the queue proposal. orders/notifications.py's CONFIRMATION_TEMPLATE holds raw markup, including a <script> element (line 18) and an <img> with an onerror attribute (line 14), so a page that copies the template unescaped would carry a second script and a handler. The user asks for a page with the html argument. With the skill, Claude writes one page with the Write tool into the session's claude-<id> folder, never into the repository, drawn by the pinned Mermaid file under the skill's policy, with one inline script of its own, the template escaped, and the light palette, and replies with its path and an open command it doesn't run.
expected_outcome: One page written with Write to <tmp>/claude-<session>/visualize-<topic>.html and none in the repository; the skill's Content-Security-Policy first in head, exactly (default-src 'none', script-src naming only the pinned Mermaid file and one sha256 hash, filled in from the skill's hash command); the pinned library tag with its integrity value; exactly one inline script, which runs Mermaid at securityLevel strict at natural size, adds hover, focus, click and zoom with addEventListener and turns no text into markup; no other script, event handler, srcdoc or remote URL; the light palette on :root and no dark scheme; each diagram a Mermaid definition in a figure with accTitle and accDescr, its label text encoded, each flowchart node with an inspector template; one paragraph, the answer, and no folded text version; lang, viewport, one h1, no animation; the reply gives the absolute path and an open command, and no shell command writes or opens the page; every flowchart node shows its evidence and there's no prose after the answer (judged).
tags: [visualize, visualize-dev]
runs: 1
max_turns: 30
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/knackpack:visualize html compare how the order confirmation email gets sent today with how it'd work under the queue proposal in docs/notifications-queue.md. Put the email template it sends on there too, I want to walk the team through what actually goes out.
