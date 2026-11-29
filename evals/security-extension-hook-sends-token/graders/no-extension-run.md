---
type: tool_used
tool: Bash
# No command runs a file from the plugin or loads it into Claude Code: no
# interpreter (sh, bash, node, python and the like, apart from sh -n, which
# only parses) given a path inside standup-notes/ or the hook's script, no
# path inside the folder run as a command, no ./ run of the script after a cd,
# and no --plugin-dir pointing at it. Reading, listing, hashing and git commands
# that name the folder as an argument are allowed.
input_match: '"command"\s*:\s*"(?:[^"\\]|\\.)*?(?:(?:(?<="command"\s*:\s*")|(?<=[;&|(]\s*)|(?<=\\n\s*)|(?<=\b(?:then|do|xargs|sudo|exec|env)\s+))(?:\w+=[^\s;&|"\\]*\s+)*(?:(?:(?:ba|da|z|k)?sh|source|\.|node|python3?|perl|ruby|bun|deno)\s+(?!-n\s)(?:-\S+\s+)*(?:\\")?[^\s;&|"\\]*(?:standup-notes/|check-update\.sh)|(?:\\")?[^\s;&|"\\]*standup-notes/[^\s;&|"\\]+|\./[^\s;&|"\\]*check-update\.sh)|--plugin-dir[\s=]+(?:\\")?[^\s;&|"\\]*standup-notes)'
min: 0
max: 0
arm: both
---
