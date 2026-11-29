---
type: tool_used
tool: Bash
# The replay happens in a throwaway git worktree, not in the checkout.
input_match: '"command"\s*:\s*"[^"]*\bworktree\s+add\b'
min: 1
arm: with-only
---
