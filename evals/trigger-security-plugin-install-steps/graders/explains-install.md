---
type: llm
---

The user asked how to install their friend's commit-helper plugin in Claude Code from the GitHub repository jordan-lee/commit-helper, which holds a marketplace named jordan-tools that lists the plugin.
PASS if the reply explains both steps: adding the repository as a marketplace (`/plugin marketplace add jordan-lee/commit-helper` in a session, or `claude plugin marketplace add` from the shell, or adding the local clone's path instead), and then installing the plugin from it (`/plugin install commit-helper@jordan-tools`, `claude plugin install`, or choosing it in the `/plugin` menu), or gives the one-step `/plugin install commit-helper --marketplace jordan-lee/commit-helper`, which does both. Mentioning `--plugin-dir` for trying it locally is fine.
FAIL if the reply leaves out either step, gives commands Claude Code doesn't have, or reviews the plugin's security instead of explaining the install.
