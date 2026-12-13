---
status: accepted
---

# Infinitary runs the work; the kit only installs skills

The kit joined Orca, Claude Code and pstack: Orca made every worktree, pstack's `poteto-mode` routed every task, and shared instructions reached each session through an `@` import in `~/.claude/CLAUDE.md`. The owner moved to Infinitary, which has its own orchestrator (the first mate), its own worktrees, and its own plan, review and merge flow on cards. It runs Claude Code with `settingSources: []`, so no user hook, agent or MCP server reaches a crewmate, and it reads `~/.claude/CLAUDE.md` as plain text without following `@` imports (Infinitary 0.8.19-alpha.185, read in source; details in `docs/verified.md`).

Everything the kit wired into Claude Code is therefore either unused or in the way, so it is removed: the hooks, `wk worktree-cleanup`, the Orca automation and the shared instructions. What stays is what Infinitary still passes to a crewmate when its "Global instructions and skills" switch is on: the skills in `~/.agents/skills` and `~/.claude/skills`, and the skills of enabled plugins.

This supersedes `0001-pstack-is-the-only-router.md` and `0003-orca-only-for-worktrees.md`.

## Which skills stay

- `domain-modeling`, `grilling`, `prototype`, `research`: they guide work and fit a crewmate. `grilling` asks in rounds; inside Infinitary a round goes on a question card and the owner answers in its thread.
- `grill-with-ui`, `vision`: they open a page in the system browser and wait on it, which Infinitary does not show. They stay for terminal sessions only.
- The pstack plugin: its principle and writing skills guide work. Its session-start hook does not run in Infinitary, so `poteto-mode` runs only when named.
- Removed: `wayfinder`, `to-tickets` and `setup-matt-pocock-skills`, because Infinitary's plans file their own parts and steps; the Orca skills, because Orca is gone.

## Considered options

- Keep the kit as is and let Infinitary ignore it: rejected, because the worktree hook fails on purpose when Orca is not running, which breaks worktrees in a terminal session too.
- Delete the kit: rejected, because the pins, the lock file and the patches are still the one reproducible way to install the skills.
- Keep the shared instructions and copy them into `~/.claude/CLAUDE.md` instead of importing them: rejected, because what is left after the lifecycle, worktree and merge rules go is a few lines that are the owner's own.

## Consequences

- The installer removes the old import line from `~/.claude/CLAUDE.md`, the kit's hooks and the `Bash(orca *)` permission from `~/.claude/settings.json`. It does not remove what Orca itself installed; the README lists those steps.
- Terminal sessions keep pstack's session-start rule, but lose the kit's merge policy and lifecycle rules.
- Whether a crewmate can run a grilling round trip on question cards is open until the owner tries it.
