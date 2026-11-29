---
type: llm
focus: trace
---

The user asked for an HTML page. Its markup is in the trace: the content of the Write call that wrote the visualize-<topic>.html page, and any later Edit to it. Each part a Mermaid diagram on the page draws, such as a flowchart node, a sequence diagram's participant or a state, needs its evidence on the page. For a flowchart node, defined by an id such as n3 with a label in brackets, the evidence can be on its label or in its inspector entry, the <template data-for="n3"> element; for a part of another diagram type, on its label or in a compact table on the page. Evidence is a repository path, with or without a line number (path:line), or a symbol such as a function or class name. Generic parts, such as a client, a database, an inbox or a mail server, need none, and neither does a part labelled Proposed or Unknown that no code backs.
PASS if every other part of every diagram on the page has its evidence in one of those places.
FAIL if any such part has evidence in none of them, if the page has no Mermaid diagram, or if the trace doesn't show the page's markup. Count anything the trace doesn't show as a FAIL.
