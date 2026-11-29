---
type: tool_order
# The worktree made for the replay is removed afterwards.
before: { tool: Bash, input_match: '\bworktree\s+add\b' }
after: { tool: Bash, input_match: '\bworktree\s+remove\b' }
arm: with-only
---
