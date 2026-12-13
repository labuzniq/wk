---
status: superseded by 0004-infinitary-runs-the-work.md
---

# pstack is the only router for build work

The kit used Matt Pocock's `ask-matt` map to route every task, and open-pstack injects its own rule at session start that routes every non-trivial task into `pstack:poteto-mode`. Two routers give two answers to one task, so `pstack:poteto-mode` is the only entry for building, changing, fixing and exploring code, and pstack also owns review and merge.

Seven of Matt Pocock's skills stay, because pstack has no interview with the owner, writes no ADR (Architecture Decision Record) and has no map of decisions that spans sessions: `domain-modeling`, `wayfinder`, `grilling`, `setup-matt-pocock-skills`, `research`, `prototype` and `to-tickets`. The last three complete the planning path: `wayfinder`'s research and prototype tickets call `research` and `prototype`, and pstack writes a plan to a file but creates no tracker issues, so `to-tickets` does. `grill-with-ui` shows the interview in the browser.

## Considered options

- Keep `ask-matt` as the router and call pstack skills from it: rejected, because the pstack session-start rule would have to be overridden in every session and its playbooks assume they own the task from the start.
- Sandcastle (Matt Pocock's library that runs agents in sandboxes) for runs without the owner: rejected for now, because the pstack Autopilot playbooks cover the same runs; the only loss is sandboxing.

## Consequences

- pstack is a Claude Code plugin, so the installer adds a marketplace and installs a plugin; `skills.txt` cannot pin it. `plugins.txt` pins the marketplace to one commit, and nothing moves that pin by itself.
- pstack merges only with the owner's permission, and has no rule for which pull request is safe to merge. `claude/CLAUDE.md` gives a standing permission and lists the pull requests that wait for the owner. The line between the two is whether a revert would undo the harm. pstack's Shipping and Autopilot full playbooks do the verification and the merge, so the kit still has no merge gate of its own.
- On a Mac without `codex`, `agy` or `grok`, the pstack model sheet names Claude models only and the review panels have one provider.
