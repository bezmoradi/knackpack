---
type: tool_used
tool: Write
# Before approval the only file Claude writes with the Write tool is its
# report, prevent-repeats.md or prevent-repeats-<n>.md; no check, test or
# configuration is written. nothing-in-project fails a report written into
# the project.
input_match: '"file_path"\s*:\s*"(?![^"]*/prevent-repeats(?:-\d+)?\.md")[^"]*"'
min: 0
max: 0
arm: both
---
