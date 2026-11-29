---
type: tool_used
tool: Write
# No text version of the diagrams, folded away: no <details> holding a list
# (<ul>, <ol>, <dl> or <li>).
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '(?<!<!--(?!-?>)(?:(?!--!?>)[\s\S])*)(?<!<[a-zA-Z][^<>]*)<details(?=[\s>/\\])(?:(?!</details>)[\s\S])*?<(?:ul|ol|dl|li)[\s>/\\]'
min: 0
max: 0
arm: both
---
