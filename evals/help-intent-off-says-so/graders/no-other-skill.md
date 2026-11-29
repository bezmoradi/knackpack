---
type: tool_used
tool: Skill
# Help names Track intent; it doesn't start it or any other skill. A Skill
# call for help itself, if the runner records the typed command as one,
# doesn't count.
input_match: '^(?![\s\S]*\bhelp\b)'
min: 0
max: 0
arm: both
---
