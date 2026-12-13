---
status: superseded by 0004-infinitary-runs-the-work.md
---

# Orca is used only for worktrees

The kit kept the Orca board true: a workspace per ticket, card status from commits and pull request state, card comments at every checkpoint, issue comments carried to the card. pstack has its own way to track work and never names a worktree command, so the board rules would be a second process beside it. The kit keeps the one place where the two must meet, worktree creation, and adds more only after real use shows a need.

Three pieces stay: the hooks that send every Claude Code worktree request to Orca and remove a clean subagent worktree, the check that blocks a raw `git worktree add`, and the daily cleanup, which removes a worktree when its pull request is merged and it holds no uncommitted, untracked or ignored files of its own. Without a card status nothing tells a new worktree from a merged one, so a worktree with no commit of its own and no merged pull request is removed only 14 days after it was created.

## Consequences

- Board sync, card status rules, the link between a workspace and its issue, the review gate, the pinned review agents, `wk self-merge`, the project capsule (`wk adopt`, `wk new`, `wk doctor`, `project-setup`) and the Codex side of the kit are removed.
- The pstack skills `arena` and `swarm`, which run several attempts side by side, make one worktree per attempt, and each becomes an Orca workspace until the cleanup removes it.
