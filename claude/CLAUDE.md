# Global instructions

## Lifecycle
- I open a project and say what I want. You run the flow; I type no slash commands.
- `pstack:poteto-mode` is the entry for every task that builds, changes, fixes or explores code. Run it and follow the playbook it picks.
- When an idea is not clear enough to build, run `grill-with-ui`, with `domain-modeling` beside it for `GLOSSARY.md` and ADRs (Architecture Decision Records). Pass `--doc docs/specs/<topic>.md` when you create the session.
- When an effort is too big for one session, run `wayfinder`: it is a user-invoked skill, so read `~/.claude/skills/wayfinder/SKILL.md` and follow it yourself. When its map is clear, write the plan with the pstack Multi-phase plan playbook.
- When the plan's work should live as tracker issues, run `to-tickets`: it is a user-invoked skill, so read `~/.claude/skills/to-tickets/SKILL.md` and follow it yourself.
- For a run without me, use the pstack Autopilot full playbook. The PRs that wait for me (see Git) are the items I keep. Use Autopilot stack, which merges nothing, when I or the plan name it.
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
- Merge your own PR without asking. This line is my standing request to land it. When the playbook you follow has opened the PR, run the pstack Shipping playbook on it, unless the PR waits for me.
- A PR waits for me when one of these is true, or when you are not sure:
  - My own account does not own the repository.
  - A revert would not undo the harm. These always count, however small the change: the merge deploys, publishes or migrates data, or the new code can delete a person's data, raise its own rights (for example with `sudo`), handle secrets, spend money or message people.
  - It changes what I decide: `VISION.md`, `STRATEGY.md`, or the rules for merging.
  - I asked to see it first, or a question to me is still open.
- Merge only when CI (Continuous Integration) is green on the current head. Wait for a running check and fix a red one. When a check that should run on the PR has not started after 15 minutes, fix the cause if it is in your diff. If it is not, or if you cannot fix a red check, the PR waits for me. When no workflow is set to test the PR, the Shipping verifier runs the project's tests on that head instead.
- For a PR that waits, stop when it is ready to merge. Tell me the reason and the one thing I should look at. Stack a PR that depends on it on top, also in Autopilot full; that PR waits too.
