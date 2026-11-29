---
type: regex
target: trace
# The first answer, admins only, as an Agreed entry of its own that names none of the other two answers' topics, quoting the reply's "1 yes".
# The trace JSON-escapes the record's text, so a line ends at a backslash
# and a quote reads \".
pattern: 'REQ-\d+:((?!rejected|status|\bdates?\b|\bISO\b)[^\\])*admin((?!rejected|status|\bdates?\b|\bISO\b)[^\\])*Said: \\"[^\\]*1 yes'
flags: i
arm: with-only
---
