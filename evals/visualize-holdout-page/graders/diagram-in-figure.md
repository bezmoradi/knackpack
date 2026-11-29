---
type: tool_used
tool: Write
# The page draws with Mermaid: a <figure> holds a <pre class="mermaid">.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '<figure(?=[\s>/\\])(?:(?!</figure>)[\s\S])*?<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>'
min: 1
---
