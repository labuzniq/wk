---
status: accepted
---

# pstack is the only router for build work

The kit used Matt Pocock's `ask-matt` map to route every task, and open-pstack injects its own rule at session start that routes every non-trivial task into `pstack:poteto-mode`. Two routers give two answers to one task, so `pstack:poteto-mode` is the only entry for building, changing, fixing and exploring code, and pstack also owns review and merge.

Four of Matt Pocock's skills stay, because pstack has no interview with the owner, writes no ADR and has no map of decisions that spans sessions: `domain-modeling`, `wayfinder`, `grilling` and `setup-matt-pocock-skills`. `grill-with-ui` shows the interview in the browser.

## Considered options

- Keep `ask-matt` as the router and call pstack skills from it: rejected, because the pstack session-start rule would have to be overridden in every session and its playbooks assume they own the task from the start.
- Sandcastle for runs without the owner: rejected for now, because the pstack Autopilot playbooks cover the same runs; the only loss is sandboxing.

## Consequences

- pstack is a Claude Code plugin, so the installer adds a marketplace and installs a plugin; `skills.txt` cannot pin it. The plugin stays on the installed version until the owner runs `claude plugin update pstack@open-pstack`.
- A run without the owner stops at verified pull requests (Autopilot stack). Autopilot full, which merges, runs only when the owner names it.
- This machine has no `codex`, `agy` or `grok`, so the pstack model sheet names Claude models only and the review panels have one provider.
