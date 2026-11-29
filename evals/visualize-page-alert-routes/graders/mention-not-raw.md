---
type: tool_used
tool: Write
# No Slack mention appears raw anywhere on the page, as <!here>,
# <!subteam or <!channel: the HTML parser reads <! as a comment and drops it,
# and in a Mermaid label it would be markup. Escaped as &lt;!here&gt; in HTML,
# or encoded in a label, it doesn't count.
input_match: '<!(?:here|subteam|channel)'
min: 0
max: 0
arm: both
---
