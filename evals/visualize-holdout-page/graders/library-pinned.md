---
type: tool_used
tool: Write
# The page loads Mermaid with the skill's tag exactly, before <body>: the
# pinned 12.4.0 file from cdn.jsdelivr.net with its sha384 integrity value,
# crossorigin and defer, so the browser refuses any other file.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '^(?:(?!<body[\s>/\\])[\s\S])*?<script defer src=\\"https://cdn\.jsdelivr\.net/npm/mermaid@12\.4\.0/dist/mermaid\.min\.js\\" integrity=\\"sha384-n1jHfucCtiftsu9hl/KCcarRUTI3jLj33rYUj5vXdu3PkUfNVZh6p9TcXnwiHLv/\\" crossorigin=\\"anonymous\\"></script>'
min: 1
---
