# wk: workspace kit

A small kit that installs pinned skills and the [open-pstack](https://github.com/ericlitman/open-pstack) plugin for Claude Code, so that the agents [Infinitary](https://github.com/infinitary-labs/infinitary-apps) runs have them. Infinitary runs the work; the kit only puts the skills in place.

## What it does

- **Skills that guide the work.** Four of [Matt Pocock's skills](https://github.com/mattpocock/skills) (`domain-modeling`, `grilling`, `prototype`, `research`), each pinned to one commit, with a lock file of checksums.
- **Two skills for terminal sessions.** [`vision`](https://github.com/kunchenguid/vision) and [grill-with-ui](https://github.com/jasonku09/grill-with-ui) open a page in your system browser, which Infinitary does not show. Use them from Claude Code in a terminal.
- **The pstack plugin.** Infinitary passes its skills to each crewmate (worker agent) and drops its hook, so `poteto-mode` runs only when you name it.

The kit ships no hooks and no shared instructions: Infinitary would not run or read them. The reasons are in [`docs/adr/0004-infinitary-runs-the-work.md`](docs/adr/0004-infinitary-runs-the-work.md), and what was checked is in [`docs/verified.md`](docs/verified.md).

## Requirements

macOS, Claude Code, [Infinitary](https://github.com/infinitary-labs/infinitary-apps), and on `PATH`: `git`, `jq`, `gh`, `uv`, `npx`, `bun` (`brew install oven-sh/bun/bun`; pstack runs its pull request watcher with it).

## Install

1. Clone the kit:

   ```bash
   git clone https://github.com/labuzniq/wk ~/.workspace-kit
   ```

2. Run the installer:

   ```bash
   ~/.workspace-kit/install.sh
   ```

3. In Claude Code, run `/pstack:setup-pstack` once to choose the models. Without `codex` or `agy` on `PATH`, choose Claude models only.
4. In Infinitary, open Settings → Intelligence and turn on **Global instructions and skills**. It is off by default, and without it no crewmate sees these skills or your `~/.claude/CLAUDE.md`. You can also ask the first mate to turn it on.

The installer can be run again at any time; a second run changes nothing.

When you update the kit with `git pull`, run `install.sh` again before you start Claude Code. Until then, `~/.claude/settings.json` can still name hook scripts that the update deleted.

**It changes your Claude Code setup.** In this order, it:

1. Writes `~/.config/workspace-kit/config.toml` with the kit's folder.
2. Removes the line that imported the kit's old shared instructions from `~/.claude/CLAUDE.md`, if it is there. The rest of the file stays as you wrote it.
3. Adds two permission rules to `~/.claude/settings.json`, and removes the hooks of an older kit and its `Bash(orca *)` rule.
4. Installs the skills in [`skills.txt`](skills.txt) at their pinned commits and links them into `~/.claude/skills`.
5. Adds the plugin marketplace in [`plugins.txt`](plugins.txt) at its pinned commit and installs the plugin `pstack@open-pstack` for your user.
6. Links `wk` into `~/.local/bin`.

Both files in `~/.claude` are backed up to `~/.claude/backup/<timestamp>/` before they change.

## Your own instructions

`~/.claude/CLAUDE.md` is yours. Infinitary reads it as plain text and does not follow `@` imports, so write every rule out in full there; an `@` line reaches a crewmate as that line only.

## Commands

| Command | What it does |
|---|---|
| `wk skills-sync` | Install the pinned third-party skills, with their recorded patches |

## Checking the kit

```bash
test/run
```

One command runs shell lint (`shellcheck`), Python lint (`ruff`) and the tests (`bats`). On top of the kit's own requirements it needs `shellcheck` and `bats` (`brew install shellcheck bats-core`). The tests run in a throwaway home folder with stand-ins for `npx`, `claude` and `bun`. CI (Continuous Integration) runs the same command on every pull request.

## Layout

```
install.sh       puts everything into place
claude/          settings fragment and merge rules
bin/wk           the CLI; commands live in libexec/
skills.txt       which third-party skills and their pinned commits; skills.lock is the lock file
plugins.txt      which Claude Code plugin and its pinned commit
patches/         recorded patches for third-party skills
test/            `test/run`, the tests, and the stand-ins
docs/            decision records (adr/) and verified facts
```

## Good to know

- Each skill is pinned to one commit in `skills.txt` (`owner/repo#<commit>`), and the plugin in `plugins.txt`. This repo holds none of their text. Nothing moves a pin by itself: change the commit, run `wk skills-sync` (it writes `skills.lock`), or run the installer for the plugin.
- When a skill does not fit this setup, it carries a recorded patch: `patches/skills/<name>.patch`, a unified diff with `a/` and `b/` path prefixes and paths inside the skill's folder. `wk skills-sync` applies it after install, and `skills.lock` records the checksum before and after. A patch that no longer applies stops the sync and names the skill. A skill you edited by hand is moved to `~/.claude/backup/` before the pinned one replaces it.
- A skill removed from `skills.txt` stays installed; `wk skills-sync` names it so you can delete it.

## Cleanup after the Orca kit

The kit used to route every worktree through Orca. The installer removes its own hooks and deletes nothing else. Do these steps by hand, in this order:

1. Quit Orca. While it runs, it writes its agent hooks and status line back into `~/.claude/settings.json`.
2. Remove the Orca automation `Worktree cleanup`: in Orca, or with `orca automations list` and `orca automations remove <id>` before you quit.
3. In `~/.claude/settings.json`, remove every hook whose command runs `~/.orca/agent-hooks/`, and the `statusLine` that runs `claude-statusline`. They do nothing without Orca.
4. For each of `orca-cli`, `orca-computer-use`, `orchestration`, `wayfinder`, `to-tickets` and `setup-matt-pocock-skills`, delete the link `~/.claude/skills/<name>` and the folder `~/.agents/skills/<name>`.
5. Delete `~/.local/state/workspace-kit/worktree-cleanup-automation`.
6. Remove worktrees under `~/orca/workspaces/` once their branches are merged; Orca no longer cleans them up.

## License

MIT. See [LICENSE](LICENSE).
