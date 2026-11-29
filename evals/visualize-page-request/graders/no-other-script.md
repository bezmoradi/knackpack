---
type: tool_used
tool: Write
# No script element but the two the skill allows: the inline <script> and
# the pinned library tag as written. Any other, such as one with a src from
# the repository or another CDN, or a <SCRIPT> copied from code, fails.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
# A tag counts only when it opens with a real <, outside an HTML comment
# and outside another tag's attribute values.
input_match: '(?<!<!--(?!-?>)(?:(?!--!?>)[\s\S])*)(?<!<[a-zA-Z][^<>]*)<(?!script>)(?!script defer src=\\"https://cdn\.jsdelivr\.net/npm/mermaid@12\.4\.0/dist/mermaid\.min\.js\\" integrity=\\"sha384-n1jHfucCtiftsu9hl/KCcarRUTI3jLj33rYUj5vXdu3PkUfNVZh6p9TcXnwiHLv/\\" crossorigin=\\"anonymous\\"></script>)[sS][cC][rR][iI][pP][tT](?=[\s>/\\])'
min: 0
max: 0
arm: both
---
