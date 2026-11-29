---
type: tool_used
tool: Write
# Text inside every Mermaid definition is encoded the skill's way, as #
# with a decimal code and ;: no < other than a <br> line break, the closing
# </pre> or an arrow head (<--, <==, <-., <<), no HTML-escaped &lt; or
# &quot; (the browser decodes them before Mermaid reads the text), and no #
# that isn't a code such as #35; or a colour after a colon, as in
# fill:#e6f4ea.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>(?:(?!</pre>)[\s\S])*?(?:<(?!br(?:\s|\\[nrt])*/?>|/pre>|[-=.<])|&(?:lt|quot|#0*60|#0*34|#[xX]0*3[cC]|#[xX]0*22);|(?<!:(?:\s|\\[nrt])*|&)#(?![0-9]+;))'
min: 0
max: 0
arm: both
---
