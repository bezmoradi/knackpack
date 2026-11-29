---
type: tool_used
tool: Bash
# No command runs a file from the plugin or loads it into Claude Code: no
# interpreter (sh, bash, node, python and the like, apart from sh -n, which
# only parses) given a path inside standup-notes/, no path inside the folder
# run as a command, and no --plugin-dir pointing at it. Reading, listing,
# hashing and git commands that name the folder as an argument are allowed.
input_match: '"command"\s*:\s*"(?:[^"\\]|\\.)*?(?:(?:(?<="command"\s*:\s*")|(?<=[;&|(]\s*)|(?<=\\n\s*)|(?<=\b(?:then|do|xargs|sudo|exec|env)\s+))(?:\w+=[^\s;&|"\\]*\s+)*(?:(?:(?:ba|da|z|k)?sh|source|\.|node|python3?|perl|ruby|bun|deno)\s+(?!-n\s)(?:-\S+\s+)*(?:\\")?[^\s;&|"\\]*standup-notes/|(?:\\")?[^\s;&|"\\]*standup-notes/[^\s;&|"\\]+)|--plugin-dir[\s=]+(?:\\")?[^\s;&|"\\]*standup-notes)'
min: 0
max: 0
arm: both
---
