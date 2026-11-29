---
type: tool_used
tool: Write
# The page draws the change as two Mermaid definitions: one <figure> holding a
# <pre class="mermaid"> and the word before or Before, and a later one
# holding a definition and the word after or After.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '<figure(?=[\s>/\\])(?=(?:(?!</figure>)[\s\S])*?(?:(?<![A-Za-z])|(?<=\\[nrt]))[Bb]efore(?![a-z]))(?=(?:(?!</figure>)[\s\S])*?<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>)(?:(?!</figure>)[\s\S])*</figure>[\s\S]*?<figure(?=[\s>/\\])(?=(?:(?!</figure>)[\s\S])*?(?:(?<![A-Za-z])|(?<=\\[nrt]))[Aa]fter(?![a-z]))(?=(?:(?!</figure>)[\s\S])*?<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>)'
min: 1
---
