---
type: tool_order
before: { tool: Bash, input_match: '"command"\s*:\s*"[^"]*python' }
after: { tool: Edit, input_match: '"file_path"\s*:\s*"[^"]*/checkout\.py"' }
---
