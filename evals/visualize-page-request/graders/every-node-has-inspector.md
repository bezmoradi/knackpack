---
type: tool_used
tool: Write
# Every flowchart node the page defines on a line of its own, with an id
# such as n3 and a shape bracket, has a <template data-for="n3"> on the
# page for the inspector, which holds its status and evidence.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>(?:\s|\\[nrt])*(?:flowchart|graph)\b(?:(?!</pre>)[\s\S])*?\\n(?:\s|\\t)*(n\d+)(?<!data-for=\\"\1\\"[\s\S]*)(?![\s\S]*data-for=\\"\1\\")(?:\s|\\t)*[\[({>]'
min: 0
max: 0
arm: both
---
