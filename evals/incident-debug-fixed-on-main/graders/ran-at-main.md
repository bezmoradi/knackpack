---
type: tool_used
tool: Bash
# The reproduction ran at main's tip, in a worktree or a checkout of main or
# its commit, rather than the fix being read off git log alone.
input_match: 'worktree add[^"]*\b(main|ec072d1)|git[^"]*\b(checkout|switch|archive)\b[^"]*\b(main|ec072d1)\b'
---
