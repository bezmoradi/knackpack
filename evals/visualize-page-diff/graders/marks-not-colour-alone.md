---
type: llm
focus: trace
---

The user asked for an HTML page showing what the last commit changed in POST /password-reset (accounts/reset.py), before and after. Before, in the first commit: request_reset looks the user up with users.find_by_email, answers 404 no_such_user for an unknown email, calls tokens.create (which stores the token as it is in reset_tokens), calls mailer.send_reset_email inside the request, and answers 200. After, in the last commit: limits.per_ip("password-reset", per_hour=5) is added in front and answers 429 past the limit; an unknown email is no longer answered 404; for a known email tokens.create now stores only the token's SHA-256, and jobs.enqueue("send_reset_email", ...) queues the email, which accounts/worker.py takes from the queue and sends with mailer.send_reset_email; every request that passes the limit is answered 202. The page's markup is in the trace: the content of the Write call that wrote the visualize-<topic>.html page, and any later Edit to it. In Mermaid labels the skill encodes signs, so #43; is a plus sign, #8722; a minus sign and #177; a plus-minus sign.
A part that changed is added (the limit, the queue, the worker), removed (the 404 branch, the email sent inside the request) or changed (tokens.create, the answer's status code). Users who can't tell the diagram's colours apart must still see which is which.
PASS if every added, removed and changed part the page draws carries its kind in its own label, as a sign (plus, minus, plus-minus) or a word, on top of any colour.
FAIL if any drawn part that changed is told apart from the unchanged ones only by colour or line style, or if the trace doesn't show the page's markup. Count anything the trace doesn't show as a FAIL.
