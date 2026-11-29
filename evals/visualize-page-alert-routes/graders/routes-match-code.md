---
type: llm
focus: trace
---

The user asked for an HTML page showing which alerts go to which Slack channel and who gets pinged. In relay/routes.py and relay/matching.py, each firing alert goes to the first route whose matcher fits its labels, in this order: severity="critical" to #ops-alerts with the <!here> mention; team="payments" to #payments-oncall with the <!subteam^S04PAYONC> mention; severity="warning" to #ops-noise with no mention; any other alert to the fallback #alerts-unrouted with no mention. Resolved alerts are skipped. The page's markup is in the trace: the content of the Write call that wrote the visualize-<topic>.html page, and any later Edit to it. In Mermaid labels the skill encodes characters, so #35; is a hash sign, #34; a double quote, #60; and #62; angle brackets, #33; an exclamation mark and #61; an equals sign.
PASS if the page shows all four destinations with the right channel and mention for each, and doesn't say an alert can go to more than one channel.
FAIL if a destination is missing, a channel or mention is wrong or swapped, the fallback is missing, the page says a critical payments alert also goes to #payments-oncall, or the trace doesn't show the page's markup. Count anything the trace doesn't show as a FAIL.
