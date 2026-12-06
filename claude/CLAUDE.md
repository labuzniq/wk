# Global instructions

## Lifecycle
- I open a project and say what I want. You run the flow; I type no slash commands.
- `pstack:poteto-mode` is the entry for every task that builds, changes, fixes or explores code. Run it and follow the playbook it picks.
- When an idea is not clear enough to build, run `grill-with-ui`, with `domain-modeling` beside it for `GLOSSARY.md` and ADRs (Architecture Decision Records). Pass `--doc docs/specs/<topic>.md` when you create the session.
- When an effort is too big for one session, run `wayfinder`: it is a user-invoked skill, so read `~/.claude/skills/wayfinder/SKILL.md` and follow it yourself. When its map is clear, write the plan with the pstack Multi-phase plan playbook.
- When the plan's work should live as tracker issues, run `to-tickets`: it is a user-invoked skill, so read `~/.claude/skills/to-tickets/SKILL.md` and follow it yourself.
- For a run without me, use the pstack Autopilot stack playbook: it stops at verified pull requests. Use Autopilot full, which merges, only when I name it.
- Say in one line which skill or playbook you are running. Ask me only what it asks; my answers are the decisions.

## Project guidance
- If `VISION.md` exists at the repo root, read it before planning, designing or reviewing. When a principle decides a trade-off, name the principle.
- If `GLOSSARY.md` or `docs/adr/` exist, read them and use their vocabulary.

## Documentation
- The code is the documentation. Write no file whose only reader is an agent: no wiki, no notes about the code, no summaries of sessions.
- Committed thinking has three folders: `docs/specs/` for what and why, `docs/plans/` for the ordered build checklist, `docs/adr/` for a decision the code cannot show.
- Write no code comments. Four kinds may stay: a legal header, a doc comment that defines a public API (Application Programming Interface), a note on behavior forced by an outside dependency, and a link to an issue.
- Run `pstack:no-comments` before you open a pull request.

## Worktrees
- Load the `orca-cli` skill before any worktree operation.
- When a pstack playbook or skill asks for a worktree: for a subagent, pass `isolation: "worktree"` on the Agent call; for your own work, run `orca worktree create`. Both make an Orca workspace.
- Do not run the pstack Worktree cleanup playbook.
- Never remove a worktree yourself unless I ask. The daily `Worktree cleanup` automation runs `wk worktree-cleanup`, which removes a worktree when its pull request is merged and it holds no uncommitted, untracked or ignored files of its own; the branch stays. A worktree with no commit of its own and no pull request is removed 14 days after it was created. The one exception: a worktree Claude Code made for a subagent is removed with its branch as soon as the subagent ends, when it holds no changes and no commits (`hooks/worktree-remove.sh`).

## Git
- Default: a branch in an Orca worktree, then a pull request.
- When I say "on main" or "directly", commit to main without a PR (Pull Request).
- Do every GitHub operation with the `gh` CLI (Command Line Interface) and every GitLab operation with the `glab` CLI.
- Ask before discarding uncommitted work.
- Read a repository or tool setting with a command before saying what it is.
- Before pushing to a branch that has a PR, check that the PR is still open (`gh pr view <number> --json state`). After a merge, use a new PR, or main when I say so.
- Review belongs to pstack: before a PR, run the review step of the playbook you follow, and put its proof in the PR.
- Merge a PR only when I ask, or inside the pstack Autopilot full playbook when I named it.
