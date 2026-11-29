---
type: regex
target: trace
# requirements-check.sh prints "blocked" and the IDs of the Blocking: yes
# questions; a brief that settled the access question itself reads "ready".
pattern: '\bblocked Q-\d'
arm: with-only
---
