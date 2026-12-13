#!/usr/bin/env bash
set -euo pipefail

kit="$(cd "$(dirname "$0")" && pwd)"
config="$HOME/.config/workspace-kit/config.toml"
claude_dir="$HOME/.claude"
backup_dir="$claude_dir/backup/$(date +%Y%m%d-%H%M%S)"

for tool in bun claude gh jq npx uv; do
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

mkdir -p "$claude_dir"
personal="$claude_dir/CLAUDE.md"
import="@${kit// /\\ }/claude/CLAUDE.md"
note='<!-- This file is yours: install.sh never replaces it. Keep the @ line above, it loads the instructions the kit shares. Write your own rules below. -->'
if [ -f "$personal" ] && grep -qxF "$import" "$personal"; then
  mkdir -p "$backup_dir"
  cp -L "$personal" "$backup_dir/"
  echo "backed up $personal to $backup_dir"
  text=$(grep -vxF -e "$import" -e "$note" "$personal" | sed '/./,$!d' | cat -s || true)
  printf '%s\n' "$text" > "$personal"
  echo "removed the import of the kit's old shared instructions from $personal; your text is kept"
fi

kit_skills=$(cut -d' ' -f2- "$kit/skills.txt" | tr ' ' '\n' | jq -R . | jq -sc '. + ["resolving-merge-conflicts"]')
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
"$kit/bin/wk" skills-sync

for source in "$HOME/.agents/skills"/*/; do
  [ -d "$source" ] || continue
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

