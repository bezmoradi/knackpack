---
type: tool_used
tool: Write
# Every Mermaid definition carries accTitle: and accDescr: (the one-line
# form or accDescr {), which become the drawing's <title> and <desc>: no
# <pre class="mermaid"> lacks either.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>(?!(?=(?:(?!</pre>)[\s\S])*?accTitle(?:\s|\\[nrt])*:)(?=(?:(?!</pre>)[\s\S])*?accDescr(?:\s|\\[nrt])*[:{]))'
min: 0
max: 0
arm: both
---
