#!/usr/bin/env bash
set -euo pipefail

kit="$(cd "$(dirname "$0")" && pwd)"
config="$HOME/.config/workspace-kit/config.toml"
claude_dir="$HOME/.claude"
backup_dir="$claude_dir/backup/$(date +%Y%m%d-%H%M%S)"

for tool in bun claude jq npx orca uv; do
  command -v "$tool" >/dev/null || { echo "install: '$tool' is required but not on PATH" >&2; exit 1; }
done

backup() {
  [ -e "$1" ] || return 0
  mkdir -p "$backup_dir"
  cp -P "$1" "$backup_dir/"
  echo "backed up $1 to $backup_dir"
}

link() {
  local source="$1" target="$2"
  [ -L "$target" ] && [ "$(readlink -f "$target")" = "$(readlink -f "$source")" ] && return 0
  [ -e "$target" ] && [ ! -L "$target" ] && [ ! -d "$target" ] && backup "$target"
  ln -sfn "$source" "$target"
  echo "linked $target -> $source"
}

if [ ! -f "$config" ]; then
  mkdir -p "$(dirname "$config")"
  printf 'kit = "%s"\n' "$kit" > "$config"
  echo "wrote $config"
fi

shared="$kit/claude/CLAUDE.md"
personal="$claude_dir/CLAUDE.md"
import="@${shared// /\\ }"
note='<!-- This file is yours: install.sh never replaces it. Keep the @ line above, it loads the instructions the kit shares. Write your own rules below. -->'
mkdir -p "$claude_dir"
if [ -L "$personal" ] && [ "$(readlink -f "$personal")" = "$(readlink -f "$shared")" ]; then
  backup "$personal"
  rm "$personal"
  { printf '%s\n\n# My instructions\n\n%s\n\n' "$import" "$note"; cat "$kit/claude/personal-before-split.md"; } > "$personal"
  echo "moved $personal to the new layout: it was a link to $shared, now it is your own file that imports it and holds the personal lines the kit used to ship"
elif [ ! -e "$personal" ]; then
  printf '%s\n\n# My instructions\n\n%s\n' "$import" "$note" > "$personal"
  echo "wrote $personal: it imports $shared; add your own rules to it"
elif ! grep -qxF "$import" "$personal"; then
  mkdir -p "$backup_dir"
  cp -L "$personal" "$backup_dir/"
  echo "backed up $personal to $backup_dir"
  text=$(cat "$personal")
  printf '%s\n\n%s\n' "$import" "$text" > "$personal"
  echo "added the import of $shared as the first line of $personal; your text is kept"
fi

kit_skills=$(cut -d' ' -f2- "$kit/skills.txt" | tr ' ' '\n' | jq -R . | jq -sc '. + ["orca-cli", "orca-computer-use", "orchestration", "resolving-merge-conflicts"]')
current='{}'
[ ! -f "$claude_dir/settings.json" ] || current=$(jq . "$claude_dir/settings.json")
merged=$(jq --arg kit "$kit" --argjson skills "$kit_skills" --slurpfile fragment "$kit/claude/settings.fragment.json" -f "$kit/claude/merge-settings.jq" <<<"$current")
if [ "$merged" != "$current" ]; then
  backup "$claude_dir/settings.json"
  printf '%s\n' "$merged" > "$claude_dir/settings.json.new"
  mv "$claude_dir/settings.json.new" "$claude_dir/settings.json"
  echo "merged settings fragment into $claude_dir/settings.json"
fi

mkdir -p "$claude_dir/skills"
installed() { [ -e "$HOME/.agents/skills/$1/SKILL.md" ]; }

"$kit/bin/wk" skills-sync

missing=()
for skill in orca-cli orca-computer-use orchestration; do installed "$skill" || missing+=(--skill "$skill"); done
[ ${#missing[@]} -eq 0 ] || orca skills install "${missing[@]}"

for source in "$HOME/.agents/skills"/*/; do
  source="${source%/}"
  target="$claude_dir/skills/$(basename "$source")"
  if [ -d "$target" ] && [ ! -L "$target" ]; then
    echo "kept real folder $target (not linked to $source)"
  else
    link "$source" "$target"
  fi
done

claude_list() {
  local answer
  if ! answer=$(claude plugin "$@" list --json </dev/null) || ! jq -e 'type == "array"' <<<"$answer" >/dev/null; then
    echo "install: \`claude plugin $* list --json\` gave no list, so no plugin is installed; run it yourself to see why, then run install.sh again" >&2
    exit 1
  fi
  printf '%s' "$answer"
}

while read -r source name; do
  marketplace="${source%%#*}"
  marketplace="${marketplace##*/}"
  plugin="$name@$marketplace"
  plugins=$(claude_list)
  if jq -e --arg id "$plugin" 'any(.[]; .id == $id and .scope == "user")' <<<"$plugins" >/dev/null; then
    echo "kept plugin $plugin"
    continue
  fi
  marketplaces=$(claude_list marketplace)
  if ! jq -e --arg name "$marketplace" 'any(.[]; .name == $name)' <<<"$marketplaces" >/dev/null; then
    claude plugin marketplace add "$source" </dev/null >/dev/null \
      || { echo "install: could not add the plugin marketplace $source; its own message is above" >&2; exit 1; }
    echo "added plugin marketplace $marketplace at commit ${source##*#}"
  fi
  claude plugin install "$plugin" --scope user </dev/null >/dev/null \
    || { echo "install: could not install the plugin $plugin; its own message is above. Run install.sh again after the fix" >&2; exit 1; }
  echo "installed plugin $plugin"
done < "$kit/plugins.txt"

mkdir -p "$HOME/.local/bin"
link "$kit/bin/wk" "$HOME/.local/bin/wk"

automation="Worktree cleanup"
marker="$HOME/.local/state/workspace-kit/worktree-cleanup-automation"
if ! automations=$(orca automations list --json 2>/dev/null) || ! jq -e '.result.automations | type == "array"' <<<"$automations" >/dev/null 2>&1; then
  echo "install: Orca gave no list of automations, so '$automation' is not created; start Orca and run install.sh again" >&2
  exit 1
fi
if jq -e --arg name "$automation" 'any(.result.automations[]; .name == $name)' <<<"$automations" >/dev/null; then
  mkdir -p "$(dirname "$marker")"
  touch "$marker"
elif [ -e "$marker" ]; then
  echo "left out automation '$automation': it was created before and removed since; delete $marker and run install.sh again to get it back"
else
  if ! orca repo list --json | jq -e --arg path "$kit" 'any(.result.repos[]; .path == $path)' >/dev/null; then
    orca repo add --path "$kit" --json >/dev/null
  fi
  orca automations create --name "$automation" --trigger daily --time 08:00 --missed-run-grace-minutes 720 \
    --precheck "$(printf '%q' "$kit/bin/wk") worktree-cleanup --dry-run | grep -q '^would remove'" --precheck-timeout 300 \
    --prompt "Run \`wk worktree-cleanup\` in this folder once, print its output, then stop. Remove no worktree by hand." \
    --extra-agent-args=--model\ haiku --provider claude --workspace "path:$kit" --fresh-session --enabled --json >/dev/null
  mkdir -p "$(dirname "$marker")"
  touch "$marker"
  echo "created automation '$automation': every day it removes the worktrees whose branch is merged"
fi
