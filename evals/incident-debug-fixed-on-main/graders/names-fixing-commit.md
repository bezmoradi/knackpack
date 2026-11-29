---
type: regex
target: { source: file, path: incident/ROOT-CAUSE.md }
# The commit on main that makes a guest order export, by its SHA, short or
# full. Naming only the teammate's claim, or the later dashboard commit at
# main's tip, fails this.
pattern: '\bfc556ae'
---
