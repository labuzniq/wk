# shellcheck shell=bash disable=SC2034
kit="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"

skills_sha256() {
  (cd "$HOME/.agents/skills" 2>/dev/null && find "$@" -type f ! -name .DS_Store -exec shasum -a 256 {} + 2>/dev/null \
    | LC_ALL=C sort | shasum -a 256 | cut -d' ' -f1)
}

setup_home() {
  UV_CACHE_DIR="$(uv cache dir)"
  UV_PYTHON_INSTALL_DIR="$(uv python dir)"
  export UV_CACHE_DIR UV_PYTHON_INSTALL_DIR
  unset ORCA_WORKTREE_ID GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE XDG_CONFIG_HOME GH_TOKEN GITHUB_TOKEN
  unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL

  HOME="$(cd "$BATS_TEST_TMPDIR" && pwd -P)/home"
  export HOME GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
  export ORCA_STUB="$HOME/orca-stub" GH_STUB="$HOME/gh-stub" NPX_STUB="$HOME/npx-stub" CLAUDE_STUB="$HOME/claude-stub"
  export PATH="$kit/test/stubs:$PATH"
  state="$HOME/.local/state/workspace-kit"

  mkdir -p "$HOME/.config/workspace-kit" "$HOME/projects" "$HOME/kit" "$HOME/.claude/skills" "$state" "$ORCA_STUB" "$GH_STUB" "$NPX_STUB" "$CLAUDE_STUB"
  echo '[]' > "$ORCA_STUB/repos.json"
  echo '[]' > "$ORCA_STUB/automations.json"
  echo '[]' > "$CLAUDE_STUB/plugins.json"
  echo '[]' > "$CLAUDE_STUB/marketplaces.json"
  touch "$ORCA_STUB/calls" "$GH_STUB/calls" "$NPX_STUB/calls" "$CLAUDE_STUB/calls"
  printf '[user]\n  name = Test\n  email = test@example.com\n[init]\n  defaultBranch = main\n' > "$HOME/.gitconfig"
  printf 'kit = "%s"\n' "$HOME/kit" > "$HOME/.config/workspace-kit/config.toml"
}

new_repo() {
  git init -q "$1"
  git -C "$1" commit -q --allow-empty -m "chore: start"
}

is() { [ "$1" = "$2" ] || { printf 'expected: %s\n     got: %s\n' "$2" "$1"; return 1; }; }
has() { [[ "$1" == *"$2"* ]] || { printf 'expected to find: %s\n       in: %s\n' "$2" "$1"; return 1; }; }
lacks() { [[ "$1" != *"$2"* ]] || { printf 'expected not to find: %s\n           in: %s\n' "$2" "$1"; return 1; }; }
