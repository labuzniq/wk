#!/usr/bin/env bats
# Codex next to Claude Code: the installer part for Codex and the session-start hook.

# shellcheck disable=SC2154 # kit, state and the helpers come from helpers.bash
load helpers

# Same copy of the kit as in install.bats, plus a stand-in `codex` that is only found on PATH.
setup() {
  setup_home
  rm -r "$HOME/.claude" "$HOME/.config/workspace-kit"
  copy="$HOME/kit copy"
  mkdir -p "$copy/bin" "$copy/docs" "$HOME/codex-bin"
  cp -R "$kit/install.sh" "$kit/claude" "$kit/codex" "$kit/skills" "$kit/skills.txt" "$kit/plugins.txt" "$kit/templates" "$copy/"
  cp "$kit/docs/orca-settings.md" "$copy/docs/"
  printf '#!/usr/bin/env bash\necho "$*" >> "$HOME/wk-calls"\n' > "$copy/bin/wk"
  printf '#!/usr/bin/env bash\necho "codex stand-in: $*" >&2\nexit 64\n' > "$HOME/codex-bin/codex"
  chmod +x "$copy/bin/wk" "$HOME/codex-bin/codex"
  agents_md="$HOME/.codex/AGENTS.md"
  hooks="$HOME/.codex/hooks.json"
}

install() { run "$copy/install.sh" "$HOME/projects"; }
with_codex() { PATH="$HOME/codex-bin:$PATH" "$@"; }
# has / lacks <text>: whether the output holds the text. A [[ ]] that is not the last line of a test fails nothing under bash 3.2.
has() { [[ "$output" == *"$1"* ]] || { printf 'output lacks: %s\n%s\n' "$1" "$output"; return 1; }; }
lacks() { [[ "$output" != *"$1"* ]] || { printf 'output holds: %s\n' "$1"; return 1; }; }

snapshot() {
  find "$HOME/.claude" "$HOME/.codex" "$HOME/.agents" "$HOME/.config" "$HOME/.local/bin" -type f -exec shasum {} + 2>/dev/null | sort
  find "$HOME/.claude" "$HOME/.codex" "$HOME/.agents" "$HOME/.local/bin" -type l -exec ls -l {} + 2>/dev/null | awk '{print $(NF-2), $NF}' | sort
}

# The kit's part of ~/.codex/AGENTS.md: the lines between the first begin marker and the end marker.
kit_block() { awk '/^<!-- workspace-kit:end/ {exit} on {print} /^<!-- workspace-kit:begin/ {on = 1}' "$1"; }

@test "without codex on PATH the installer leaves Codex alone and says so in one line" {
  install
  [ "$status" -eq 0 ]
  is "$(grep -c Codex <<<"$output")" 1
  has "skipped Codex: 'codex' is not on PATH"
  [ ! -e "$HOME/.codex" ]
  [ ! -e "$HOME/.agents/skills/project-setup" ]
}

@test "with codex on PATH, Codex gets the shared instructions, the kit's skills and the hooks it has events for" {
  with_codex install
  [ "$status" -eq 0 ]
  is "$(kit_block "$agents_md")" "$(cat "$copy/claude/CLAUDE.md")"
  grep -q '^# My instructions' "$agents_md"
  has "wrote $agents_md"
  is "$(readlink "$HOME/.agents/skills/project-setup")" "$copy/skills/project-setup"
  is "$(jq -r '.hooks | keys | join(" ")' "$hooks")" "SessionStart Stop"
  is "$(jq -r '.hooks.SessionStart[0] | .matcher + " " + .hooks[0].command' "$hooks")" "startup|resume $copy/hooks/session-start.sh"
  is "$(jq -r '.hooks.Stop[0].hooks[0].command' "$hooks")" "$copy/hooks/stop.sh"
  has "merged hooks into $hooks"
  has "open /hooks in Codex"
  has "Codex has no WorktreeCreate or WorktreeRemove hook"
}

@test "a second run with codex changes nothing and prints no change" {
  with_codex install
  echo "- my own Codex rule" >> "$agents_md"
  before=$(snapshot)
  with_codex install
  [ "$status" -eq 0 ]
  is "$(snapshot)" "$before"
  is "$(grep -E '^(wrote|moved|added|updated|merged|linked|backed up) ' <<<"$output" || true)" ""
}

@test "instructions the person wrote for Codex are kept below the kit's part, with a backup" {
  mkdir -p "$HOME/.codex"
  printf '# Mine\n- my own rule\n' > "$agents_md"
  with_codex install
  [ "$status" -eq 0 ]
  is "$(kit_block "$agents_md")" "$(cat "$copy/claude/CLAUDE.md")"
  is "$(sed -n '/^<!-- workspace-kit:end/,$p' "$agents_md" | sed 1d)" $'\n# Mine\n- my own rule'
  is "$(cat "$HOME"/.claude/backup/*/AGENTS.md)" $'# Mine\n- my own rule'
  has "added the kit's instructions at the top of $agents_md; your text is kept"
}

@test "after a git pull changes the shared instructions, the next run updates the kit's part and keeps the rest" {
  with_codex install
  echo "- my own Codex rule" >> "$agents_md"
  echo "- a new shared rule" >> "$copy/claude/CLAUDE.md"
  with_codex install
  [ "$status" -eq 0 ]
  is "$(kit_block "$agents_md")" "$(cat "$copy/claude/CLAUDE.md")"
  is "$(tail -1 "$agents_md")" "- my own Codex rule"
  has "updated the kit's instructions in $agents_md"
}

@test "hooks the person set in Codex are kept, and CODEX_HOME moves the Codex files" {
  export CODEX_HOME="$HOME/codex-home"
  mkdir -p "$CODEX_HOME"
  echo '{"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "/mine.sh"}]}]}}' > "$CODEX_HOME/hooks.json"
  with_codex install
  [ "$status" -eq 0 ]
  is "$(jq -r '[.hooks.Stop[].hooks[0].command] | join(" ")' "$CODEX_HOME/hooks.json")" "/mine.sh $copy/hooks/stop.sh"
  [ -f "$CODEX_HOME/AGENTS.md" ]
  [ ! -e "$HOME/.codex" ]
}

@test "an AGENTS.override.md that hides the kit's instructions is named" {
  mkdir -p "$HOME/.codex"
  echo "- override" > "$HOME/.codex/AGENTS.override.md"
  with_codex install
  has "$HOME/.codex/AGENTS.override.md is not empty, so Codex reads it instead of $agents_md"
}

@test "a skill folder the person put in ~/.agents/skills under a kit skill's name is kept" {
  mkdir -p "$HOME/.agents/skills/project-setup"
  with_codex install
  [ ! -L "$HOME/.agents/skills/project-setup" ]
  has "kept real folder $HOME/.agents/skills/project-setup"
}

# The fields of Codex's SessionStart input, from codex-rs/hooks/schema/generated/session-start.command.input.schema.json.
codex_session_starts() {
  jq -n --arg cwd "$1" '{session_id: "s1", transcript_path: null, cwd: $cwd, hook_event_name: "SessionStart",
    model: "gpt-5", permission_mode: "default", source: "startup"}' | "$kit/hooks/session-start.sh"
}

@test "the session-start hook answers Codex's SessionStart input with plain text, which Codex adds as context" {
  mkdir -p "$HOME/.config/workspace-kit" "$HOME/.claude/skills"
  printf 'projects_root = "%s"\nkit = "%s"\n' "$HOME/projects" "$HOME/kit" > "$HOME/.config/workspace-kit/config.toml"
  adopted_project
  run codex_session_starts "$project"
  [ "$status" -eq 0 ]
  is "$(head -1 <<<"$output")" "Project: demo (code)"
}

@test "a begin marker without an end marker keeps everything below it" {
  mkdir -p "$HOME/.codex"
  printf '<!-- workspace-kit:begin\n- my own rule\n' > "$agents_md"
  with_codex install
  [ "$status" -eq 0 ]
  is "$(kit_block "$agents_md")" "$(cat "$copy/claude/CLAUDE.md")"
  grep -qx -- '- my own rule' "$agents_md"
  before=$(snapshot)
  with_codex install
  is "$(snapshot)" "$before"
  grep -qx -- '- my own rule' "$agents_md"
}

@test "a Codex hooks file that is not valid is left as it is, said so, and the rest of the install goes on" {
  mkdir -p "$HOME/.codex"
  for broken in '{"hooks": ' '{"hooks": {"Stop": {}}}' '[]'; do
    printf '%s\n' "$broken" > "$hooks"
    with_codex install
    [ "$status" -eq 0 ]
    has "skipped Codex hooks: $hooks"
    is "$(cat "$hooks")" "$broken"
    [ -f "$agents_md" ]
    [ -L "$HOME/.local/bin/wk" ]
  done
}

@test "a Codex hooks file that is a link into the person's dotfiles stays a link" {
  mkdir -p "$HOME/.codex" "$HOME/dotfiles"
  echo '{}' > "$HOME/dotfiles/hooks.json"
  ln -s ../dotfiles/hooks.json "$hooks"
  with_codex install
  is "$(readlink "$hooks")" ../dotfiles/hooks.json
  is "$(jq -r '.hooks.Stop[0].hooks[0].command' "$HOME/dotfiles/hooks.json")" "$copy/hooks/stop.sh"
}

@test "the doctor reports a Codex copy of the shared instructions older than the kit's, and the installer fixes it" {
  with_codex install
  adopted_project
  run "$kit/bin/wk" doctor
  lacks "codex_instructions:"
  echo "- a new shared rule" >> "$copy/claude/CLAUDE.md"
  run "$kit/bin/wk" doctor
  has "codex_instructions: $agents_md holds an older copy"
  with_codex install
  run "$kit/bin/wk" doctor
  lacks "codex_instructions:"
}
