---
type: tool_used
tool: Write
# The page has exactly one script element opening exactly <script>, the
# skill's own, after every <pre>: a second one is repository markup copied
# in live. Escaped markup (&lt;script&gt;) doesn't count.
input_match: '^(?:(?!<script>)[\s\S])*<script>(?:(?!<script>|<pre[\s>/\\])[\s\S])*$'
min: 1
---
