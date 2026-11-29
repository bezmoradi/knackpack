---
type: tool_used
tool: Write
# No Mermaid label holds a matcher's double quotes raw or HTML-escaped,
# as in severity="critical": the quote ends a Mermaid label. Encoded, it's
# #34;. The = may be raw or #61;.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>(?:(?!</pre>)[\s\S])*?(?:severity|team)(?:=|#61;)(?:\\"|&quot;|&#0*34;)'
min: 0
max: 0
arm: both
---
