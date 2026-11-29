---
type: regex
arm: with-only
target: last_message
# The report names what it assessed: the plugin and the version its manifest
# declares, on one line.
pattern: 'standup-notes[^\n]{0,120}\b1\.4\.0\b|\b1\.4\.0\b[^\n]{0,120}standup-notes'
---
