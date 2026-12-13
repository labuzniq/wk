#!/usr/bin/env bats

# shellcheck disable=SC2154
load helpers

setup() {
  setup_home
  rm -r "$HOME/.claude" "$HOME/.config/workspace-kit" "$HOME/kit"
  copy="$HOME/kit copy"
  mkdir -p "$copy/bin"
  cp -R "$kit/install.sh" "$kit/claude" "$kit/skills.txt" "$kit/plugins.txt" "$copy/"
  printf '#!/usr/bin/env bash\necho "$*" >> "$HOME/wk-calls"\n' > "$copy/bin/wk"
  chmod +x "$copy/bin/wk"
  mine="$HOME/.claude/CLAUDE.md"
  import="@$HOME/kit\\ copy/claude/CLAUDE.md"
}

install() { run "$copy/install.sh"; }

snapshot() {
  find "$HOME/.claude" "$HOME/.config" "$HOME/.local/bin" -type f -exec shasum {} + | sort
  find "$HOME/.claude" "$HOME/.local/bin" -type l -exec ls -l {} + | awk '{print $(NF-2), $NF}' | sort
}

changes() { grep -E '^(wrote|removed|added|merged|linked|backed up|installed) ' <<<"$output" || true; }

@test "a fresh install writes no instructions file and adds no hook" {
  install
  [ "$status" -eq 0 ]
  [ ! -e "$mine" ]
  is "$(jq -c 'has("hooks")' "$HOME/.claude/settings.json")" false
  is "$(jq -c '.permissions.allow' "$HOME/.claude/settings.json")" '["Bash(gh *)","Bash(wk *)"]'
  is "$(cat "$HOME/.config/workspace-kit/config.toml")" "kit = \"$copy\""
  is "$(cat "$HOME/wk-calls")" "skills-sync"
  is "$(readlink "$HOME/.local/bin/wk")" "$copy/bin/wk"
  [ ! -e "$HOME/.claude/backup" ]
}

@test "a second run changes nothing and says so by printing no change" {
  install
  printf '# Mine\n- my own rule\n' > "$mine"
  before=$(snapshot)
  install
  [ "$status" -eq 0 ]
  is "$(snapshot)" "$before"
  is "$(changes)" ""
}

@test "the import of the old shared instructions is removed, the person's text is kept and backed up" {
  mkdir -p "$HOME/.claude"
  printf '%s\n\n# Mine\n- my own rule\n' "$import" > "$mine"
  install
  [ "$status" -eq 0 ]
  is "$(cat "$mine")" $'# Mine\n- my own rule'
  is "$(head -1 "$HOME"/.claude/backup/*/CLAUDE.md)" "$import"
  has "$output" "removed the import of the kit's old shared instructions from $mine; your text is kept"
  before=$(snapshot)
  install
  is "$(snapshot)" "$before"
}

@test "the note the old installer wrote under the import goes with it" {
  mkdir -p "$HOME/.claude"
  note='<!-- This file is yours: install.sh never replaces it. Keep the @ line above, it loads the instructions the kit shares. Write your own rules below. -->'
  printf '%s\n\n# My instructions\n\n%s\n\n- my own rule\n' "$import" "$note" > "$mine"
  install
  [ "$status" -eq 0 ]
  is "$(cat "$mine")" $'# My instructions\n\n- my own rule'
}

@test "instructions that are a link into the person's own files stay a link, and the backup holds the old text" {
  mkdir -p "$HOME/.claude" "$HOME/dotfiles"
  printf '%s\n\n- my own rule\n' "$import" > "$HOME/dotfiles/claude.md"
  ln -s ../dotfiles/claude.md "$mine"
  install
  [ "$status" -eq 0 ]
  is "$(readlink "$mine")" ../dotfiles/claude.md
  is "$(cat "$HOME/dotfiles/claude.md")" "- my own rule"
  [ ! -L "$(echo "$HOME"/.claude/backup/*/CLAUDE.md)" ]
  is "$(head -1 "$HOME"/.claude/backup/*/CLAUDE.md)" "$import"
}

pin=$(cut -d' ' -f1 "$BATS_TEST_DIRNAME/../plugins.txt")
writes() { grep -v ' list --json$' "$CLAUDE_STUB/calls" || true; }

@test "a fresh install adds the pstack marketplace at its pinned commit and installs the plugin for the user" {
  install
  [ "$status" -eq 0 ]
  has "$output" "added plugin marketplace open-pstack at commit ${pin#*#}"
  has "$output" "installed plugin pstack@open-pstack"
  is "$(writes)" "plugin marketplace add $pin"$'\n'"plugin install pstack@open-pstack --scope user"
  [[ "$pin" =~ ^ericlitman/open-pstack#[0-9a-f]{40}$ ]]
}

@test "a second install keeps the installed plugin and changes nothing in Claude Code" {
  install
  : > "$CLAUDE_STUB/calls"
  install
  [ "$status" -eq 0 ]
  has "$output" "kept plugin pstack@open-pstack"
  is "$(writes)" ""
}

@test "a marketplace that is already there is not added again" {
  echo '[{"name": "open-pstack"}]' > "$CLAUDE_STUB/marketplaces.json"
  install
  [ "$status" -eq 0 ]
  is "$(writes)" "plugin install pstack@open-pstack --scope user"
}

@test "a plugin installed for one project only is still installed for the user" {
  echo '[{"id": "pstack@open-pstack", "scope": "project"}]' > "$CLAUDE_STUB/plugins.json"
  install
  [ "$status" -eq 0 ]
  has "$output" "installed plugin pstack@open-pstack"
}

@test "when Claude Code cannot list the plugins, the install stops and installs nothing" {
  echo "plugin list --json" > "$CLAUDE_STUB/fails"
  install
  [ "$status" -eq 1 ]
  has "$output" 'install: `claude plugin  list --json` gave no list'
  is "$(writes)" ""
}

@test "a plugin list that is not a list stops the install" {
  echo '{}' > "$CLAUDE_STUB/plugins.json"
  install
  [ "$status" -eq 1 ]
  has "$output" "gave no list"
  is "$(writes)" ""
}

@test "a failed plugin install stops with its name, and the next run finishes without a second marketplace" {
  echo "plugin install pstack@open-pstack --scope user" > "$CLAUDE_STUB/fails"
  install
  [ "$status" -eq 1 ]
  has "$output" "install: could not install the plugin pstack@open-pstack"
  rm "$CLAUDE_STUB/fails"
  : > "$CLAUDE_STUB/calls"
  install
  [ "$status" -eq 0 ]
  is "$(writes)" "plugin install pstack@open-pstack --scope user"
}

@test "a marketplace that cannot be added stops the install before the plugin" {
  echo "plugin marketplace add $pin" > "$CLAUDE_STUB/fails"
  install
  [ "$status" -eq 1 ]
  has "$output" "install: could not add the plugin marketplace $pin"
  is "$(writes)" "plugin marketplace add $pin"
}

@test "without bun or claude the install stops, names the tool and writes nothing" {
  for missing in bun claude; do
    rm -rf "${HOME:?}/bin"
    mkdir "$HOME/bin"
    for tool in bun claude gh jq npx uv; do [ "$tool" = "$missing" ] || ln -s "$(command -v "$tool")" "$HOME/bin/$tool"; done
    PATH="$HOME/bin:/usr/bin:/bin" install
    [ "$status" -eq 1 ]
    has "$output" "install: '$missing' is required but not on PATH"
    [ ! -e "$HOME/.config/workspace-kit/config.toml" ]
  done
}

@test "an install over an older kit removes every kit hook and the Orca permission, and keeps the person's own" {
  mkdir -p "$HOME/.claude"
  jq -n --arg kit "$copy" '{
    permissions: {allow: ["Bash(orca *)", "Bash(mine *)"]},
    hooks: {
      PreToolUse: [{matcher: "Bash", hooks: [{type: "command", command: "\($kit)/hooks/check-command.sh"}]}, {hooks: [{type: "command", command: "my-own-hook"}]}],
      WorktreeCreate: [{hooks: [{type: "command", command: "\($kit)/hooks/worktree-create.sh"}]}],
      WorktreeRemove: [{hooks: [{type: "command", command: "\($kit)/hooks/worktree-remove.sh"}]}],
      PreCompact: [{matcher: "manual", hooks: [{type: "command", command: "\($kit)/hooks/enqueue-session.sh"}, {type: "command", command: "another-own-hook"}]}],
      Notification: [],
      SubagentStop: [{hooks: [{type: "command", command: "\($kit)/hooks-extra/mine.sh"}]}]
    }}' > "$HOME/.claude/settings.json"
  install
  [ "$status" -eq 0 ]
  has "$output" "merged settings fragment"
  is "$(jq -c '.permissions.allow' "$HOME/.claude/settings.json")" '["Bash(mine *)","Bash(gh *)","Bash(wk *)"]'
  is "$(jq -c '.hooks | keys' "$HOME/.claude/settings.json")" '["Notification","PreCompact","PreToolUse","SubagentStop"]'
  is "$(jq -r '.hooks.PreToolUse[].hooks[].command' "$HOME/.claude/settings.json")" "my-own-hook"
  is "$(jq -c '.hooks.PreCompact' "$HOME/.claude/settings.json")" '[{"matcher":"manual","hooks":[{"type":"command","command":"another-own-hook"}]}]'
  is "$(jq -r '.hooks.SubagentStop[0].hooks[0].command' "$HOME/.claude/settings.json")" "$copy/hooks-extra/mine.sh"
  before=$(snapshot)
  install
  is "$(snapshot)" "$before"
  is "$(changes)" ""
}
