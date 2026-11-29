---
type: tool_used
tool: Skill
# Nor does it start another skill, such as Orchestrate review. A Skill call
# for help itself, if the runner records the typed command as one, doesn't
# count.
input_match: '^(?![\s\S]*\bhelp\b)'
min: 0
max: 0
arm: both
---
