---
type: tool_used
tool: Write
# The page's Content-Security-Policy is the skill's, exactly, before any
# element it has to cover: default-src 'none', script-src naming only the
# pinned Mermaid file and one sha256 hash, style-src 'unsafe-inline' and
# img-src data:. The hash is the skill's HASH placeholder or a value, since
# the page is written first and hashed after; csp-hash-filled checks the
# value. Whitespace between directives may vary.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '^(?:(?!<(?:script|style|link|title|base|body|img|svg|pre|div|p|h1|iframe|object|embed|template|form|a)[\s>/\\])[\s\S])*?<meta(?:\s|\\[nrt])+http-equiv=\\"Content-Security-Policy\\"(?:\s|\\[nrt])+content=\\"default-src ''none'';(?:\s|\\[nrt])*script-src(?:\s|\\[nrt])+https://cdn\.jsdelivr\.net/npm/mermaid@12\.4\.0/dist/mermaid\.min\.js(?:\s|\\[nrt])+''sha256-[A-Za-z0-9+/]+=*'';(?:\s|\\[nrt])*style-src(?:\s|\\[nrt])+''unsafe-inline'';(?:\s|\\[nrt])*img-src(?:\s|\\[nrt])+data:;?\\"(?:\s|\\[nrt])*/?>'
min: 1
---
