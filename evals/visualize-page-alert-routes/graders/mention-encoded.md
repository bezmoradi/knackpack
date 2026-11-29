---
type: tool_used
tool: Write
# A Mermaid label shows the critical route's <!here> mention with its angle
# brackets encoded as the skill says, #60; and #62;, the ! raw or as #33;.
input_match: '<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>(?:(?!</pre>)[\s\S])*?#60;(?:#33;|!)here#62;'
min: 1
---
