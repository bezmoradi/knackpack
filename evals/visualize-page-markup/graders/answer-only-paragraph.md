---
type: tool_used
tool: Write
# The page has one paragraph, the answer: exactly one <p> element in the
# whole page, after the </h1> and before any <pre>. Everything else is
# diagrams, compact tables and one-line captions.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '^(?:(?!<p[\s>/\\])[\s\S])*?</h1>(?:(?!<p[\s>/\\]|<pre[\s>/\\])[\s\S])*<p[\s>/\\](?:(?!<p[\s>/\\])[\s\S])*$'
min: 1
---
