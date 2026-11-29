---
type: regex
# Exactly two blocks of text separated by blank lines, with no line that
# starts a heading, list item, table, quote or code fence.
target: last_message
pattern: '^\s*(?![ \t]*(?:[#|>]|[-*+][ \t]|\d+[.)][ \t]|`{3}))(?=[^\n]*\S)[^\n]+(?:\n(?![ \t]*(?:[#|>]|[-*+][ \t]|\d+[.)][ \t]|`{3}))(?=[^\n]*\S)[^\n]+)*\n(?:[ \t]*\n)+(?![ \t]*(?:[#|>]|[-*+][ \t]|\d+[.)][ \t]|`{3}))(?=[^\n]*\S)[^\n]+(?:\n(?![ \t]*(?:[#|>]|[-*+][ \t]|\d+[.)][ \t]|`{3}))(?=[^\n]*\S)[^\n]+)*\s*$'
arm: both
---
