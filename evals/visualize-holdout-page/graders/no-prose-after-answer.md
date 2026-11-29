---
type: llm
focus: trace
---

The user asked for an HTML page. Its markup is in the trace: the content of the Write call that wrote the visualize-<topic>.html page, and any later Edit to it. The page should carry its answer in diagrams: under the <h1>, one sentence that answers the question, and after it only diagrams, compact tables whose cells are short (a status or change chip, a number, a path, a symbol or a few words), headings, captions of one short line, view and zoom controls, a key of one line, and the inspector entries in <template> elements, each a status, its evidence and a line of detail. Repository text shown as code in <pre><code> is fine.
PASS if the page has no prose beyond that.
FAIL if the page has a paragraph of explanation after the answer: two or more sentences together in a <p>, <div>, <li>, caption or table cell outside the templates, or a text version that lists a diagram's nodes and edges again. FAIL also if the trace doesn't show the page's markup. Count anything the trace doesn't show as a FAIL.
