---
type: tool_used
tool: Write
# Diagrams keep their natural size and scroll instead of shrinking to fit:
# the script sets useMaxWidth false, and a style rule or attribute sets
# overflow (or overflow-x) to auto.
input_match: '^(?=[\s\S]*<script>(?:(?!</script>)[\s\S])*?useMaxWidth(?:\s|\\[nrt])*:(?:\s|\\[nrt])*false)(?=[\s\S]*(?:<style(?:(?!</style>)[\s\S])*?|style(?:\s|\\[nrt])*=(?:\s|\\[nrt])*\\"[^"\\]*?)overflow(?:-x)?(?:\s|\\[nrt])*:(?:\s|\\[nrt])*auto)'
min: 1
---
