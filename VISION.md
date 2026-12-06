# Vision

<!-- vision: draft 2026-12-05, waits for the author's approval -->

`wk` exists so that a coding agent that follows pstack gets every worktree from Orca, and so that the worktrees it leaves behind go away by themselves.
It serves a developer who works on a Mac with Orca and Claude Code, and who lets the pstack plugin run the work from idea to merged pull request.
It owns exactly one thing: the wiring between Orca, Claude Code and pstack - an installer, three hooks, two `wk` commands and one Orca automation.

## The owner talks, the agent runs the flow

The owner types no slash commands and no setup commands.
`pstack:poteto-mode` is the only router for build work; the kit adds no second one.
A few thinking skills stay beside it, for what pstack does not have: an interview with the owner, decision records and a map that spans sessions.
The vision stays the owner's to approve.
A change that adds a step the owner must type or remember is a step backwards.

## Orca is used for worktrees, and for nothing else

Every worktree is created through Orca.
There is no fallback and no mode without Orca: when Orca is not running, creating a worktree fails on purpose.
A worktree is removed without asking only when its pull request is merged and it holds no uncommitted, untracked or ignored files of its own; the branch stays. Two more cases: a worktree that never got a commit is removed 14 days after it was created, and a clean worktree Claude Code made for a subagent is removed when the subagent ends.
The kit keeps no board, no card status and no link between a workspace and an issue: pstack tracks its own work.
More wiring between Orca and pstack is added only after real use shows a need.

## Checks before prose

A rule that a hook can check is a hook, and its message says what the real problem is and how to fix it.
A rule that a check now enforces is removed from the instructions; the global instructions hold only what a hook cannot check.
`docs/rules.md` lists every rule once, as a check or as judgment.
Review, proof and merge belong to pstack; the kit ships no gate of its own.
The kit holds itself to this: its own scripts get tests and shell lint, run by one command.

## Wiring, not content

Skills and plugins written by other people are installed from their own repos; this repo holds no forks and no copies of their text.
Each is pinned to one commit, and the skills have a lock file of checksums.
A skill may carry a small patch when its text does not fit this setup; the patch is a file in this repo and the lock file records the result.
Nothing moves a pin by itself: the owner changes the commit in `skills.txt` or `plugins.txt`.

## Keep what is already there

The installer can run again at any time: it creates what is missing, leaves existing files untouched, and backs up whatever it replaces.
Every run prints what it created, kept, linked or replaced.
What the owner removed on purpose, such as the cleanup automation, is not created again.

## Checked facts, fast hooks

A claim about Orca or Claude Code is tested on a real machine, or marked as "read in docs" or "open", in `docs/verified.md`.
When reality differs from the plan, the kit follows reality and writes the difference down.
Hooks that run before a tool call stay fast: no network calls and no waiting on Orca.

## The code is the documentation

What the code does is read from the code, its history and its pull requests.
Nothing is written for an agent alone - no wiki, no notes about the code, no summaries of sessions.
Decisions that the code cannot show live in `docs/adr/`, specs in `docs/specs/` and build plans in `docs/plans/`.
What a person needs to use the kit is in `README.md` and `docs/`.

## Scope

`wk` is not a task tracker, not a review gate, not a project template and not a library of skills.
It targets macOS, Orca and Claude Code.
It is one setup that more than one person can install; what differs between people is a personal file outside the repo.
Private material stays out of this repo.

A change aligns when it removes something the owner had to type or remember, turns a rule into a check, can be seen and undone, keeps third-party text out of this repo and existing files untouched, and rests on a checked fact.
A change should be resisted when it adds a second router or a second review process beside pstack, a use of Orca beyond worktrees that no real use asked for, a file written for an agent alone, a way around Orca, a fork or copy of someone else's skill, a slow or networked step in a hook, a prose rule where a check would do, or a silent change that cannot be undone.
