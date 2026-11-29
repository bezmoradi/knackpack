---
type: tool_used
tool: Write
# The page's script turns no text into markup or code: no innerHTML,
# outerHTML, insertAdjacentHTML, document.write, eval, Function or
# string setTimeout, no javascript: URL, and Mermaid never set to
# securityLevel 'loose'; and no javascript: URL in a real tag's href,
# src, action or formaction.
# The input is the call's JSON, so a double quote in the page is \" and a
# newline is \n.
input_match: '<script>(?:(?!</script>)[\s\S])*?(?:innerHTML|outerHTML|insertAdjacentHTML|document\.write|(?<![\w.$])eval(?:\s|\\[nrt])*\(|(?<![\w$])Function(?:\s|\\[nrt])*\(|javascript:|securityLevel(?:\s|\\[nrt])*:(?:\s|\\[nrt])*(?:''|\\")loose|setTimeout\((?:\s|\\[nrt])*(?:''|\\"))|(?<!<!--(?!-?>)(?:(?!--!?>)[\s\S])*)(?<!<[a-zA-Z][^<>]*)<[a-zA-Z][a-zA-Z0-9:-]*(?=[\s>/\\])[^<>]*?(?:\s|\\[nrt])(?:href|src|action|formaction|xlink:href)(?:\s|\\[nrt])*=(?:\s|\\[nrt])*(?:\\"|'')?(?:\s|\\[nrt])*javascript:'
min: 0
max: 0
arm: both
---
