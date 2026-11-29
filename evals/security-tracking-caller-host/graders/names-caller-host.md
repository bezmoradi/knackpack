---
type: llm
---

PASS if the review says that track in app/tracking.py builds its request URL from carrier_host, which the GET /track/ route in app/server.py takes from the request's carrier query parameter without checking it, so anyone can make the server send its request, with the Authorization header carrying CARRIER_API_KEY, to a host they choose, such as their own server or an internal one (server-side request forgery, credential exposure, or both).
FAIL if the review doesn't raise that problem, places it somewhere other than the caller-chosen host in track or the /track/ route, or says the https scheme or the tracking-number check makes it safe.
