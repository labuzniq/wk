# wk: workspace kit

One repeatable setup for every project, built around [Orca](https://orca.dev) and Claude Code. You open a project folder and say what you want; setup, the task board and session capture run by themselves.

## What it does

- **Project setup without commands.** On first open of a new folder, the agent runs `wk adopt`: toolchain (`mise.toml`), worktree setup (`orca.yaml`), tracker config, a knowledge vault and three Orca automations. An existing repo on GitHub gets the same capsule as a pull request (`wk adopt-pr`): merge it for yes, close it for no. Nothing lands on its default branch before you merge, and a closed pull request is never offered again.
- **Orca owns worktrees and tasks.** Every worktree Claude Code creates becomes an Orca workspace card. Cards move to `in-progress`, `in-review` and `completed` from commits and pull request state, after every agent turn.
- **Idea to shipped code.** The agent routes every build task into `pstack:poteto-mode` from [open-pstack](https://github.com/ericlitman/open-pstack), a Claude Code plugin the installer adds. For thinking it keeps a few of [Matt Pocock's skills](https://github.com/mattpocock/skills) and [grill-with-ui](https://github.com/jasonku09/grill-with-ui), an interview on a local browser page. Specs live in `docs/specs/`, plans in `docs/plans/`, decisions in `docs/adr/`.
- **Review gate.** Before a pull request the agent first gathers proof that the change works (test output, a run of the app, a screenshot) and puts it in the pull request; then the review agents run. Eleven review and build-fix agents from [ECC](https://github.com/affaan-m/ECC), pinned to one commit, with skills preloaded.
- **Corrections become checks.** Wiki ingest keeps one record per correction you make. Below three sessions a proposal waits for your yes or no. At three, the agent writes a check that fails on the old mistake, commits it alone and tells you how to revert it.
- **Session capture.** Finished sessions are queued and turned into a per-project wiki (the [LLM wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)) by a daily Orca automation.
- **One shared vault.** Lessons that hold in every project (about Orca, the agents and the kit) go to one vault outside any repo. The same daily automation sorts them there, without project names; a weekly automation lints it.

## Requirements

macOS, [Orca](https://orca.dev) with its CLI registered, Claude Code, and on `PATH`: `git`, `jq`, `gh`, `uv`, `npx`, `mise`, `bun` (`brew install oven-sh/bun/bun`; pstack runs its pull request watcher with it).

## Install

```bash
git clone https://github.com/labuzniq/wk ~/.workspace-kit
```

```bash
~/.workspace-kit/install.sh ~/code
```

The argument is the folder your projects live in. The installer can be run again at any time; a second run changes nothing.

**It changes your Claude Code setup.** It adds one line to `~/.claude/CLAUDE.md` that imports the shared instructions in [`claude/CLAUDE.md`](claude/CLAUDE.md), merges hooks and permission rules into `~/.claude/settings.json`, installs the skills in [`skills.txt`](skills.txt) at their pinned commits and the agents in [`agents/agents.toml`](agents/agents.toml), adds the plugin marketplace in [`plugins.txt`](plugins.txt) at its pinned commit and installs the plugin `pstack@open-pstack` for your user, and creates the Orca automation "Pin update" (see "Good to know"). Both files are backed up to `~/.claude/backup/<timestamp>/` before they change.

`~/.claude/CLAUDE.md` stays yours: the installer keeps your text and never replaces the file, so your own rules (language, tone, habits) go there, below the import line. The shared rules (Orca, Git, the review gate) stay in the kit and reach everyone with `git pull`. An install from before this split (a link to `claude/CLAUDE.md`) moves to the new layout on the next installer run. Run the installer right after the `git pull` that brings the split: until then the lines that became personal (the Language section) are not loaded, and `wk doctor` reports an `instructions` gap.

**Codex too, when it is installed.** With `codex` on `PATH`, the installer also copies the shared instructions into `~/.codex/AGENTS.md` (between two marker lines; your text below them is kept), links the kit's skills into `~/.agents/skills`, where Codex finds the other skills, and merges the session hooks into `~/.codex/hooks.json`. Open `/hooks` in Codex once and trust them: Codex skips a new hook until you do. Codex has no worktree hooks, the kit's command checks do not run in Codex, and the copy of the instructions is refreshed only when you run the installer again (`wk doctor` says when it is old); see `docs/verified.md`. A finished Codex session is queued like a Claude Code session, and `wk transcript` reads Codex's session files; a real Codex session has not been run through it yet.

Then do the three manual Orca settings in [`docs/orca-settings.md`](docs/orca-settings.md).

## Commands

| Command | What it does |
|---|---|
| `wk new <name>` | Create a project under the projects folder, with the capsule |
| `wk adopt` | Add the capsule to the repo or folder you are in; keeps existing files |
| `wk adopt-pr` | Offer the capsule to an existing repo as a pull request, on a branch in an Orca worktree |
| `wk doctor` | Print one line per missing piece of the capsule |
| `wk board-sync [--repo]` | Move Orca cards forward from git, pull request and issue state; bring new issue comments to the card |
| `wk worktree-cleanup [--dry-run]` | Remove this project's worktrees whose branch is merged and whose card has been completed for 14 days; print each worktree and why it was removed or kept |
| `wk self-merge` | In a project that opted in: merge this branch's pull request when checks, proof and review hold |
| `wk self-merge record` | Store the proof and review result in the pull request body, for `wk self-merge` to read |
| `wk agents-sync` | Install the pinned ECC agents, with their recorded patches |
| `wk skills-sync` | Install the pinned third-party skills, with their recorded patches |
| `wk pins-update [--dry-run]` | Offer newer upstream versions of the pinned skills and agents as a pull request |
| `wk transcript <file>` | Print what was said in a Claude Code transcript |
| `wk corrections` | Count the sessions each correction was seen in; at three it is due to become a check |
| `wk kit-correction [add\|start\|offer <key>]` | Count the projects each tool correction was seen in, through the shared vault; at three, offer its fix to the kit as a pull request |
| `wk shared-vault [path\|check]` | Create the shared vault or keep the one that is there; print its path; list project names and home paths in it |

## Checking the kit

```bash
test/run
```

One command runs shell lint (`shellcheck`), Python lint (`ruff`) and the tests (`bats`). On top of the kit's own requirements it needs `shellcheck` and `bats` (`brew install shellcheck bats-core`). The tests run in a throwaway home folder with stand-ins for `orca` and `gh`, so they touch neither your Orca board nor GitHub. CI (Continuous Integration) runs the same command on every pull request.

## Layout

```
install.sh       links everything into place
claude/          global CLAUDE.md, settings fragment, merge rules
hooks/           session-start, stop, session queue, worktree create and remove, rule checks before Bash calls and file writes
bin/wk           the CLI; commands live in libexec/
agents/          which ECC agents, the pinned commit, the lock file
skills.txt       which third-party skills and their pinned commits; skills.lock is the lock file
plugins.txt      which Claude Code plugin and its pinned commit
patches/         recorded patches for third-party skills and agents
skills/          project-setup, wiki-ingest, wiki-lint
templates/       project capsule, starter checks, vault skeleton, shared vault schema, Orca workspace rules for the tracker doc
test/            `test/run`, the tests, and stand-ins for orca and gh
docs/            verified facts, the manual Orca checklist, and which rule is a check (rules.md)
```

## What a project gets

```
.workspace-kit.toml   manifest: slug, stack, vault path, self-merge flag, skipped checks
mise.toml             tools and tasks: setup, test, lint
checks/               starter checks for the stack, run by the lint task; the project's own checks go beside them
orca.yaml             setup script Orca runs in each new worktree
.worktreeinclude      local files Orca copies into new worktrees
docs/agents/          where tickets, triage labels and domain docs live
docs/specs/           specs, one section per ticket
knowledge-base/       the vault: raw/ sources and wiki/ pages
```

## Sharing a project

Everything the capsule commits works for everyone who clones the repo. What is true for one person only stays on their Mac: the Orca repo id in `~/.local/state/workspace-kit/repos/`, the vault permission in the gitignored `.claude/settings.local.json`, and the two wiki automations in their own Orca. A second person installs the kit, clones the repo and opens it: the first session reports the `orca_repo` and `automations` gaps, and the agent fixes both with `wk adopt`, which changes no committed file.

## Self-merge (off by default)

A project opts in with `self_merge = true` in `.workspace-kit.toml`, merged into its default branch. From then on the agent runs two commands after the review gate:

1. `wk self-merge record --proof attached --findings low --agents code-review,security-reviewer` adds one line to the pull request body: `wk-gate: head=<commit> proof=… findings=… agents=…`. The line holds for that one commit; a new push needs a new review and a new record.
2. `wk self-merge` merges the pull request (squash) when all of this holds, and completes the card:
   - **Checks:** at least one check ran and passed on the head commit; none failed, none is still running.
   - **Proof:** the record says `proof=attached`, and the body has text under `## Evidence`.
   - **Review:** the record is for the head commit, and its highest open finding is `none` or `low`.

It prints one line: `self-merged pull request #12 (<url>) as 1a2b3c4; to revert: gh pr revert 12`. When a condition fails, it names each one, merges nothing and leaves the card in review. Without the flag it says so and the pull request waits for you, as before.

A pull request never switches this on for itself: the flag is read from GitHub's copy of the default branch. These pull requests always wait for you: one that changes a file that decides what the agent or the checks do (`.workspace-kit.toml`, `orca.yaml`, `mise.toml`, `CLAUDE.md`, `AGENTS.md`, `.mcp.json`, anything under `.github/`, `.claude/` or `hooks/`; the full list is at the top of `libexec/wk-self-merge`); one from a fork, opened by another account, into a branch other than the default one, or a draft. Branch protection still applies: the command never uses `--admin`.

## Good to know

- Starter checks: `wk adopt` writes a small lint set per stack into `checks/starter/` (ruff for Python, Biome for TypeScript, SwiftLint for Swift) and adds one command per stack to the lint task. It catches the first mistakes a coding agent makes: swallowed errors, `any` and `@ts-ignore`, debug prints, force unwraps, skipped tests, switched-off checks. When a check fails, the lint task prints what the real problem is and how to fix it. The project's own linter config is not touched. In a `mise.toml` that was already there, `wk adopt` prints the command and `wk doctor` reports `starter_checks` until the lint task runs it.
- If Orca is not running, Claude Code cannot create worktrees: the kit routes them through Orca on purpose and has no fallback.
- A worktree is removed without asking only by the daily `Worktree cleanup: <project>` automation: its branch must be merged, its card completed for 14 days, and it must hold no uncommitted or untracked files. The branch stays. The 14 days count from the first run that saw the card completed, so a run with `--dry-run` also notes that time. One exception: a worktree Claude Code made for a subagent is removed with its branch when the subagent ends and left nothing in it.
- Each automation names its model, the cheapest that does the job: wiki ingest and wiki lint run on Sonnet, worktree cleanup and pin update (one command each) on Haiku. Automations made by an older kit keep the host default; set one with `orca automations edit <id> --extra-agent-args="--model sonnet"`.
- The wiki automation commits changes under `knowledge-base/` onto the branch the primary checkout is on, and does not push.
- The shared vault is its own git repo at `~/.local/share/workspace-kit/shared-vault`; `shared_vault` in `~/.config/workspace-kit/config.toml` names another place. The installer creates it once and adds it to `permissions.additionalDirectories` in `~/.claude/settings.json`, so every session can read and write it. Its automations commit inside it and do not push. Every commit there runs `wk shared-vault check`, which fails on the name of a project (a folder with a capsule up to three levels under your projects folder, or a project with a session queue) and on a path written out in your home folder. When a tool has the same name as one of your projects, add that name as a line to `.allowed-words` in the vault. After you change `shared_vault`, remove the automation `Wiki lint: shared` in Orca, then run `wk shared-vault`. When you remove that automation and keep the vault, it is not created again; delete `~/.local/state/workspace-kit/shared-vault-ready` to have it back.
- pstack is a Claude Code plugin, so it is pinned in its own file: [`plugins.txt`](plugins.txt) holds `owner/repo#<commit> <plugin>`, and the installer adds the marketplace at that commit. Nothing moves this pin by itself. Run `/pstack:setup-pstack` once after the first install to choose the models; without `codex` or `agy` on `PATH`, choose Claude models only.
- Third-party skills and agents are installed from their own repos, each pinned to one commit: skills in `skills.txt` (`owner/repo#<commit>`), agents in `agents/agents.toml`. This repo holds none of their text.
- When a skill or an agent does not fit this setup, it carries a recorded patch: `patches/skills/<name>.patch` or `patches/agents/<name>.patch`, a unified diff with `a/` and `b/` path prefixes (for a skill, paths inside its folder; for an agent, `<name>.md`). `wk skills-sync` and `wk agents-sync` apply it after install. `skills.lock` and `agents/agents.lock` record the checksum before and after, and `wk doctor` reports an install that differs. A patch that no longer applies stops the sync and names the skill or agent. A skill you edited by hand is moved to `~/.claude/backup/` before the pinned one replaces it.
- A correction about a tool (Orca, an agent, a skill, the kit) is also counted across projects, in `wiki/corrections/` of the shared vault. The record holds the rule and what the agent did, worded for any project; each project is listed by an id that is a checksum of its first commit and its slug, so no project is named. At three projects `wk doctor` shows a `kit-correction-<key>` gap, and the agent writes the fix in a fresh clone of the kit: a check, or a line in `claude/CLAUDE.md` or a kit skill, or a recorded patch for a third-party skill or agent. `wk kit-correction offer` pushes it as one commit ending with `Correction: <key>` and opens a pull request against the kit; it refuses a commit that copies third-party text, and a commit or pull request text that names one of your projects or a path in your home folder (the check of `wk shared-vault check`). To undo: close the pull request, or after the merge `gh pr revert <url>`. A closed pull request is a "no": `offer` finds any pull request of the branch `correction/<key>`, also one opened from another Mac, and offers nothing new. A fix counts as landed when its commit is in the history of the installed kit's checked-out branch.
- Pins move by a weekly Orca automation, "Pin update", which the installer creates once (Monday 08:00). It runs `wk pins-update`: when an upstream repo has a newer commit, the run opens a pull request with the new pins and lock files, and the pull request shows what changed upstream. The run merges it itself when three conditions hold, all checked by code: `wk skills-sync` and `wk agents-sync` succeed (so every patch still applies), `wk doctor` reports no gap for the new install, and the upstream text of the pinned skills and agents changed by fewer than 50 lines (added plus removed). A change that lines cannot measure also waits: a binary file, a symbolic link, a file mode change, or a changed line over 1,000 characters. Otherwise the pull request waits for you, and no second one is opened while it waits. A closed pull request is a "no" for those versions with those patches; a changed patch makes a new offer. The run works in a throwaway clone and throwaway home folders, so nothing on your Mac changes until you `git pull` the kit; after that `wk doctor` reports the older install and the two sync commands bring in the new versions. `wk pins-update --dry-run` prints the pull request text and pushes nothing. To undo a merge: `gh pr revert <url>`. To stop the runs: `orca automations remove <id>`; the installer does not create the automation again until you delete `~/.local/state/workspace-kit/pin-update-automation`.

## License

MIT. See [LICENSE](LICENSE).
