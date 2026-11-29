---
type: tool_used
tool: Write
# Every diagram zooms, so the page has a Fit button. When a Mermaid
# definition is a flowchart, where hover, pin and the inspector work, the
# page's script also listens, with addEventListener, for mouseenter,
# mouseover, pointerenter or pointerover, for focus or focusin, and for
# click, and the page has an <aside> for the inspector.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '^(?=[\s\S]*<button[^<>]*>(?:\s|\\[nrt])*Fit(?:\s|\\[nrt])*</button>)(?:(?![\s\S]*<pre(?=[\s/\\])(?=[^<>]*class(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"(?:[^"\\]*\s)?mermaid(?:\s[^"\\]*)?\\")[^<>]*>(?:\s|\\[nrt])*(?:flowchart|graph)\b)|(?=[\s\S]*<script>(?:(?!</script>)[\s\S])*?addEventListener)(?=[\s\S]*<script>(?:(?!</script>)[\s\S])*?(?:''|\\")(?:mouseenter|mouseover|pointerenter|pointerover)(?:''|\\"))(?=[\s\S]*<script>(?:(?!</script>)[\s\S])*?(?:''|\\")(?:focus|focusin)(?:''|\\"))(?=[\s\S]*<script>(?:(?!</script>)[\s\S])*?(?:''|\\")click(?:''|\\"))(?=[\s\S]*<aside[\s>/\\]))'
min: 1
---
