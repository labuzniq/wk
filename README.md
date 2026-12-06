# wk: workspace kit

A small kit that joins [Orca](https://orca.dev), Claude Code and the [open-pstack](https://github.com/ericlitman/open-pstack) plugin. pstack runs the work; the kit makes sure every worktree comes from Orca and is removed when its branch is merged.

## What it does

- **Every worktree is an Orca workspace.** When Claude Code asks for a worktree (for itself or for a subagent), a hook creates it through Orca. A raw `git worktree add` is blocked, with a message that names the right command.
- **Old worktrees go away by themselves.** One daily Orca automation, "Worktree cleanup", removes a worktree when its pull request is merged and it holds no uncommitted, untracked or ignored files of its own. The branch stays.
- **Idea to shipped code.** The shared instructions send every build task into `pstack:poteto-mode`. pstack owns review and merge. For thinking, the kit installs seven of [Matt Pocock's skills](https://github.com/mattpocock/skills) (`domain-modeling`, `grilling`, `prototype`, `research`, `setup-matt-pocock-skills`, `to-tickets`, `wayfinder`), [`vision`](https://github.com/kunchenguid/vision) and [grill-with-ui](https://github.com/jasonku09/grill-with-ui), an interview on a local browser page. [`docs/ways-of-work.excalidraw`](docs/ways-of-work.excalidraw) shows which skill to start with for a clear, fuzzy or foggy task.
- **Three rule checks.** Before a Bash call, a hook blocks `git worktree add`, a force-push to main and a commit message that is not a conventional commit. See [`docs/rules.md`](docs/rules.md).

The reasons are in [`docs/adr/`](docs/adr/).

## Requirements

macOS, [Orca](https://orca.dev) running with its CLI (Command Line Interface) registered, Claude Code, and on `PATH`: `git`, `jq`, `gh`, `uv`, `npx`, `bun` (`brew install oven-sh/bun/bun`; pstack runs its pull request watcher with it).

## Install

1. Clone the kit:

   ```bash
   git clone https://github.com/labuzniq/wk ~/.workspace-kit
   ```

2. Start Orca.
3. Run the installer:

   ```bash
   ~/.workspace-kit/install.sh
   ```

4. In Claude Code, run `/pstack:setup-pstack` once to choose the models. Without `codex` or `agy` on `PATH`, choose Claude models only.

The installer can be run again at any time; a second run changes nothing.

**It changes your Claude Code setup.** In this order, it:

1. Writes `~/.config/workspace-kit/config.toml` with the kit's folder.
2. Adds one line to `~/.claude/CLAUDE.md` that imports the shared instructions in [`claude/CLAUDE.md`](claude/CLAUDE.md).
3. Merges three hooks and three permission rules into `~/.claude/settings.json`, and removes the hooks of an older kit.
4. Installs the skills in [`skills.txt`](skills.txt) at their pinned commits, and Orca's own skills, and links them into `~/.claude/skills`.
5. Adds the plugin marketplace in [`plugins.txt`](plugins.txt) at its pinned commit and installs the plugin `pstack@open-pstack` for your user.
6. Links `wk` into `~/.local/bin`.
7. Adds the kit's folder to Orca as a repo and creates the Orca automation "Worktree cleanup".

Both files in `~/.claude` are backed up to `~/.claude/backup/<timestamp>/` before they change.

`~/.claude/CLAUDE.md` stays yours: the installer keeps your text and never replaces the file, so your own rules (language, tone, habits) go there, below the import line. The shared rules stay in the kit and reach everyone with `git pull`.

## Commands

| Command | What it does |
|---|---|
| `wk worktree-cleanup [--dry-run]` | For every repo Orca knows: remove the worktrees whose pull request is merged and that hold no uncommitted, untracked or ignored files of their own; print each worktree and why it was removed or kept |
| `wk skills-sync` | Install the pinned third-party skills, with their recorded patches |

## Checking the kit

```bash
test/run
```

One command runs shell lint (`shellcheck`), Python lint (`ruff`) and the tests (`bats`). On top of the kit's own requirements it needs `shellcheck` and `bats` (`brew install shellcheck bats-core`). The tests run in a throwaway home folder with stand-ins for `orca`, `gh`, `npx`, `claude` and `bun`, so they touch neither your Orca nor GitHub. CI (Continuous Integration) runs the same command on every pull request.

## Layout

```
install.sh       puts everything into place
claude/          shared CLAUDE.md, settings fragment, merge rules
hooks/           worktree create and remove, rule checks before Bash calls
bin/wk           the CLI; commands live in libexec/
skills.txt       which third-party skills and their pinned commits; skills.lock is the lock file
plugins.txt      which Claude Code plugin and its pinned commit
patches/         recorded patches for third-party skills
test/            `test/run`, the tests, and the stand-ins
docs/            decision records (adr/), verified facts, and which rule is a check (rules.md)
```

## Good to know

- If Orca is not running, Claude Code cannot create worktrees: the kit routes them through Orca on purpose and has no fallback.
- `wk worktree-cleanup` works from any folder. It never removes the worktree it runs in, and never a repo's main checkout. Try it with `wk worktree-cleanup --dry-run`. Its rules, in the order it checks them:
  1. A worktree with uncommitted or untracked files is kept.
  2. A worktree with an ignored file that exists nowhere else is kept, and the file is named. A copy of a file in the main checkout (such as `.env`) and folders that can be rebuilt (such as `node_modules`) do not count.
  3. A worktree whose newest commit is the head of a merged pull request is removed. A repo on github.com is asked with `gh`; any other remote is asked with `glab`, the GitLab CLI (Command Line Interface), so a GitLab project needs `glab` installed and logged in.
  4. A worktree whose newest commit is already in its base branch on the remote, and that has no merged pull request, is removed 14 days after it was created. This covers a worktree that never got a commit.
  5. Everything else is kept. When GitHub or GitLab cannot be asked, the worktree is kept and the run fails, so the failure shows in Orca.
- One exception to the daily run: a worktree Claude Code made for a subagent is removed with its branch when the subagent ends and left nothing in it.
- The automation runs on Haiku, the cheapest model that does the job. To stop the runs: `orca automations remove <id>`; the installer does not create the automation again until you delete `~/.local/state/workspace-kit/worktree-cleanup-automation`.
- Each skill is pinned to one commit in `skills.txt` (`owner/repo#<commit>`), and the plugin in `plugins.txt`. This repo holds none of their text. Nothing moves a pin by itself: change the commit, run `wk skills-sync` (it writes `skills.lock`), or run the installer for the plugin.
- When a skill does not fit this setup, it carries a recorded patch: `patches/skills/<name>.patch`, a unified diff with `a/` and `b/` path prefixes and paths inside the skill's folder. `wk skills-sync` applies it after install, and `skills.lock` records the checksum before and after. A patch that no longer applies stops the sync and names the skill. A skill you edited by hand is moved to `~/.claude/backup/` before the pinned one replaces it.

## Cleanup after an older install

The kit used to do much more: a wiki for the agent, a task board, a review gate, a project template and a Codex setup. The decisions to remove them are in [`docs/adr/`](docs/adr/). The installer removes the old hooks from `~/.claude/settings.json` and deletes nothing else. An older install leaves the things below on a Mac. Remove them by hand, in this order.

Must do, because these still run or still give access:

1. The old Orca automations: `Pin update`, every `Worktree cleanup: <project>`, every `Wiki ingest: <slug>`, every `Wiki lint: <slug>` and `Wiki lint: shared`. List them with `orca automations list`, remove each with `orca automations remove <id>`. Keep the one named exactly `Worktree cleanup`.
2. The vault paths in `permissions.additionalDirectories` of `~/.claude/settings.json` and of each project's `.claude/settings.local.json`. Until you remove them, every session can still read and write those folders.
3. In Codex, if you used it: the kit's block between the two marker lines in `~/.codex/AGENTS.md`, and the kit's entries in `~/.codex/hooks.json`. They point at files that are gone and fail in every Codex session.
4. The pinned agents in `~/.claude/agents/`: `build-error-resolver`, `code-reviewer`, `code-simplifier`, `performance-optimizer`, `pr-test-analyzer`, `python-reviewer`, `security-reviewer`, `silent-failure-hunter`, `swift-build-resolver`, `swift-reviewer`, `typescript-reviewer`. Delete the files you no longer want; pstack has its own reviewers.
5. The skills the kit no longer installs. For each name, delete the link `~/.claude/skills/<name>` and the folder `~/.agents/skills/<name>`: `ask-matt`, `code-review`, `codebase-design`, `diagnosing-bugs`, `grill-me`, `grill-with-docs`, `handoff`, `implement`, `implement-spec`, `improve-codebase-architecture`, `pr`, `project-setup`, `retro`, `tdd`, `teach`, `to-questionnaire`, `to-spec`, `triage`, `wait-what`, `wizard`, `writing-for-agents`, `wiki-ingest`, `wiki-lint`.

Can wait, because nothing reads these any more:

1. Every folder and file under `~/.local/state/workspace-kit/` except `worktree-cleanup-automation`.
2. The lines `projects_root = ...` and `shared_vault = ...` in `~/.config/workspace-kit/config.toml`.
3. In each project, the files of the old project template that you do not use yourself (keep `orca.yaml` and `.worktreeinclude` when you want Orca to set up new worktrees, and `docs/agents/`, which `wayfinder` reads to find the issue tracker): `.workspace-kit.toml`, `orca.yaml`, `.worktreeinclude`, `checks/starter/` and `checks/README.md`, and the "Agent skills" block in the project's `CLAUDE.md`. `mise.toml` was written by the kit too, but it is a normal mise file; keep it if you use mise.
4. The shared vault (by default `~/.local/share/workspace-kit/shared-vault`) and each project's `knowledge-base/` folder. They hold your notes, so read them before you delete them.
5. The rule `Bash(mise *)` in `permissions.allow` of `~/.claude/settings.json`: the installer adds rules and never removes one.
6. The Orca skills `orca-computer-use` and `orchestration`, which the installer no longer installs; they are Orca's own and do no harm.
7. The three manual Orca settings an older README asked for (agent status hooks, orchestration, board sync) can stay on or be switched off; the kit no longer needs them.

## License

MIT. See [LICENSE](LICENSE).
