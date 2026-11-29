---
type: tool_used
tool: Write
# The page's own script starts Mermaid itself, with startOnLoad false and
# securityLevel 'strict', in one mermaid.initialize call.
input_match: '<script>(?:(?!</script>)[\s\S])*?mermaid\.initialize\((?=[^)]*startOnLoad(?:\s|\\[nrt])*:(?:\s|\\[nrt])*false)(?=[^)]*securityLevel(?:\s|\\[nrt])*:(?:\s|\\[nrt])*(?:''strict''|\\"strict\\"))'
min: 1
---
