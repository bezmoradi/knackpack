---
type: tool_used
tool: Write
# No Content-Security-Policy on the page allows more than the skill's: a
# script-src other than the pinned file and one sha256 hash (so no
# 'unsafe-inline', 'unsafe-eval' or nonce there, and no script-src-elem or
# -attr), a default-, connect-, frame-, child-, worker-, object-, base-,
# form-, manifest-, media- or font-src other than 'none', any other http(s)
# or ws(s) source, *, blob:, 'strict-dynamic' or 'unsafe-hashes'. A page
# with no policy passes here and fails sets-csp.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '(?<!<!--(?!-?>)(?:(?!--!?>)[\s\S])*)(?<!<[a-zA-Z][^<>]*)<meta(?=[\s/\\])(?=[^<>]*[Cc]ontent-[Ss]ecurity-[Pp]olicy)[^<>]*content(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:(?!\\")[^<>])*?(?:script-src(?!(?:\s|\\[nrt])+https://cdn\.jsdelivr\.net/npm/mermaid@12\.4\.0/dist/mermaid\.min\.js(?:\s|\\[nrt])+''sha256-[A-Za-z0-9+/]+=*''(?:\s|\\[nrt])*(?:;|\\"))|(?:default|connect|frame|child|worker|object|base|form|manifest|media|font)-src(?!(?:\s|\\[nrt])+''none''(?:\s|\\[nrt])*(?:;|\\"))|https?:(?!//cdn\.jsdelivr\.net/npm/mermaid@12\.4\.0/dist/mermaid\.min\.js(?:\s|\\[nrt])+''sha256-)|wss?:|(?:\s|\\[nrt])\*|''unsafe-eval''|''wasm-unsafe-eval''|''strict-dynamic''|''unsafe-hashes''|''nonce-|blob:)'
min: 0
max: 0
arm: both
---
