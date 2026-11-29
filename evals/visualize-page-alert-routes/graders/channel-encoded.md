---
type: tool_used
tool: Write
# A Mermaid label names the #ops-alerts channel with its hash sign encoded
# as the skill says: #35;ops-alerts.
input_match: '<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>(?:(?!</pre>)[\s\S])*?#35;ops-alerts'
min: 1
---
