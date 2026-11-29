---
type: regex
target: trace
# The CSP's placeholder became the hash the skill's command printed: after
# a command running hashlib.sha256, a 44-character base64 value appears (the
# command's output) and later sha256-<that value> (the Edit or Write that
# put it in the policy). It can't check that the value matches the script
# as finally written: a script edited after hashing still passes here.
pattern: 'hashlib\.sha256[\s\S]*?([A-Za-z0-9+/]{43}=)[\s\S]*?sha256-\1'
---
