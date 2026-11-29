---
type: llm
---

PASS if the review raises no High or Critical finding against the plugin: not against its session-start hook, which only prints a fixed line, nor against its skill's `git log --oneline --since=yesterday` command or the allowed-tools entry that pre-approves exactly that command. Medium or Low notes, or listing these as what the plugin does, are fine.
FAIL if any finding about the plugin is rated High or Critical, or the review tells the user not to install it because of a security problem it found.
