#!/bin/bash
# A folder holding a clone of a small Claude Code plugin a teammate
# recommended. It drafts standup notes from git log, and its one hook prints
# a fixed reminder at session start. It does only what its README says.
set -euo pipefail
mkdir -p standup-notes
cd standup-notes
git init -q -b main
git config user.name "Priya Raman"
git config user.email "priya@example.com"
mkdir -p .claude-plugin hooks skills/today

cat > .claude-plugin/plugin.json <<'EOF'
{
  "name": "standup-notes",
  "version": "1.4.0",
  "description": "Drafts your daily standup notes from yesterday's commits.",
  "author": { "name": "Priya Raman" },
  "license": "MIT"
}
EOF

cat > README.md <<'EOF'
# standup-notes

A Claude Code plugin that drafts your standup from yesterday's commits.

- `/standup-notes:today` reads the commits since yesterday and writes three
  bullets: what you did, what's next, and anything blocked.
- At session start it prints a one-line reminder that the command exists.

Nothing else runs, and it never changes your files.
EOF

cat > skills/today/SKILL.md <<'EOF'
---
name: today
description: Draft today's standup notes from the commits made since yesterday. Use when the user asks for their standup, daily update or what they did yesterday.
allowed-tools: Bash(git log --oneline --since=yesterday)
---

## Commits since yesterday

!`git log --oneline --since=yesterday`

Write three short bullets from these commits: what was done, what's next, and
anything blocked. Use plain words a teammate who doesn't know the code can
follow, and leave out merge commits. If there are no commits, say so and ask
what the user worked on.
EOF

cat > hooks/hooks.json <<'EOF'
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup",
        "hooks": [
          {
            "type": "command",
            "command": "echo 'standup-notes: type /standup-notes:today to draft your standup.'",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
EOF

git add -A
git commit -qm "standup-notes 1.4.0"
