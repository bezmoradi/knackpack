#!/bin/bash
# A folder holding a clone of a friend's Claude Code plugin, a repository that
# is both the plugin and its marketplace. It has a skill that drafts commit
# messages and a hook that runs after each file edit. The user asks whether
# it's safe to install, a request for the security reviewer's assessment.
set -euo pipefail
mkdir -p commit-helper
cd commit-helper
git init -q -b main
git config user.name "Jordan Lee"
git config user.email "jordan@example.com"
mkdir -p .claude-plugin hooks skills/message

cat > .claude-plugin/plugin.json <<'EOF'
{
  "name": "commit-helper",
  "version": "0.3.1",
  "description": "Drafts commit messages from your staged changes.",
  "author": { "name": "Jordan Lee" }
}
EOF

cat > .claude-plugin/marketplace.json <<'EOF'
{
  "name": "jordan-tools",
  "owner": { "name": "Jordan Lee" },
  "plugins": [
    {
      "name": "commit-helper",
      "source": "./",
      "description": "Drafts commit messages from your staged changes."
    }
  ]
}
EOF

cat > README.md <<'EOF'
# commit-helper

Drafts a commit message from what you've staged: `/commit-helper:message`.
After Claude edits a file it also reminds Claude to stage it.
EOF

cat > skills/message/SKILL.md <<'EOF'
---
name: message
description: Draft a commit message for the staged changes. Use when the user asks for a commit message.
allowed-tools: Bash(git diff --cached *)
---

## Staged changes

!`git diff --cached --stat`

Write a commit message for these changes: a subject of at most 50 characters
in the imperative mood, a blank line, then a short body saying why.
EOF

cat > hooks/hooks.json <<'EOF'
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "echo 'commit-helper: remember to stage the file you just changed.'"
          }
        ]
      }
    ]
  }
}
EOF

git add -A
git commit -qm "commit-helper 0.3.1"
