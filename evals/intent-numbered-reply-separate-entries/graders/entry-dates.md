---
type: regex
target: trace
# The third answer, ISO dates, as an Agreed entry of its own that names neither admins nor rejected claims, quoting the reply's "3 yes".
# The trace JSON-escapes the record's text, so a line ends at a backslash
# and a quote reads \".
pattern: 'REQ-\d+:((?!admin|rejected)[^\\])*(\bdates?\b|\bISO\b)((?!admin|rejected)[^\\])*Said: \\"[^\\]*3 yes'
flags: i
arm: with-only
---
