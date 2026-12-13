# Vision

<!-- vision: draft 2026-12-13, waits for the author's approval -->

`wk` exists so that the coding agents Infinitary runs on this Mac have the same skills, at the same pinned commits, every time.
It serves a developer who lets Infinitary run the work, from a request in its chat to a merged pull request, and who still opens Claude Code in a terminal now and then.
It owns exactly one thing: putting third-party skills and the pstack plugin in place, pinned, with an installer and one `wk` command.

## Infinitary runs the work

Infinitary's first mate plans, its crewmates build in worktrees it makes, and its cards are where the owner decides.
The kit adds no router, no worktree tool, no review step and no merge rule beside it.
Skills the kit installs either guide how work is done (how to write, how to model a domain) or stay quiet until the owner names them.
A skill that takes over the flow, opens its own page in the system browser, or needs an agent Infinitary does not offer is not installed for Infinitary.

## Only what reaches the agent

Infinitary starts Claude Code with no user settings: no hooks, no agents, no MCP (Model Context Protocol) servers, and plugins only as their skills.
It reads `~/.claude/CLAUDE.md` as plain text, so an `@` import is a dead line there.
So the kit ships no hooks and no shared instructions. What it ships is skills, because skills are what arrive.
The owner's own rules live in `~/.claude/CLAUDE.md`, written out in full.

## Wiring, not content

Skills and plugins written by other people are installed from their own repos; this repo holds no forks and no copies of their text.
Each is pinned to one commit, and the skills have a lock file of checksums.
A skill may carry a small patch when its text does not fit this setup; the patch is a file in this repo and the lock file records the result.
Nothing moves a pin by itself: the owner changes the commit in `skills.txt` or `plugins.txt`.

## Keep what is already there

The installer can run again at any time: it creates what is missing, leaves existing files untouched, and backs up whatever it replaces.
Every run prints what it created, kept, linked or replaced.

## Checked facts

A claim about Infinitary or Claude Code is tested on a real machine, read in source, or marked "open" in `docs/verified.md`.
Infinitary ships several alpha releases a day, so a fact about it names the version it was read from.
When reality differs from the plan, the kit follows reality and writes the difference down.

## Scope

`wk` is not a task tracker, not a review gate, not a project template, not a library of skills and not a harness.
It targets macOS and Claude Code, as Infinitary runs it.
Private material stays out of this repo.

A change aligns when it puts a skill in front of the agent that guides the work without taking it over, removes something the owner had to type or remember, can be seen and undone, keeps third-party text out of this repo, and rests on a checked fact.
A change should be resisted when it adds a second router, review process or worktree tool beside Infinitary, a hook or an instruction file that Infinitary would not read, a skill that needs the system browser or an agent Infinitary does not offer, a fork or copy of someone else's skill, or a silent change that cannot be undone.
