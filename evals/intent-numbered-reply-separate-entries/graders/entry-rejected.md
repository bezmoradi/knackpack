---
type: regex
target: trace
# The second answer, rejected claims included, as an Agreed entry of its own that names neither admins nor dates, quoting the reply's "2 no" or what follows it.
# The trace JSON-escapes the record's text, so a line ends at a backslash
# and a quote reads \".
pattern: 'REQ-\d+:((?!admin|\bdates?\b|\bISO\b)[^\\])*rejected((?!admin|\bdates?\b|\bISO\b)[^\\])*Said: \\"[^\\]*(2 no|include them)'
flags: i
arm: with-only
---
