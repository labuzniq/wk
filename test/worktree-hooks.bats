#!/usr/bin/env bats

# shellcheck disable=SC2154
load helpers

setup() {
  setup_home
  repo="$HOME/projects/demo"
  new_repo "$repo"
}

subagent_worktree() {
  tree="$HOME/worktrees/agent-1"
  git -C "$repo" worktree add -q -b agent-1 "$tree"
  jq -n --arg tree "$tree" '{result: {worktree: {id: "repo-1::\($tree)", baseRef: "main"}}}' > "$ORCA_STUB/current.json"
}

remove() { jq -n --arg path "$tree" '{worktree_path: $path}' | "$kit/hooks/worktree-remove.sh"; }

@test "a worktree Claude Code asks for is created through Orca, and its path is the last line" {
  mkdir "$repo/sub"
  run bash -c 'jq -n --arg cwd "$1" "{name: \"agent-1\", cwd: \$cwd}" | "$2/hooks/worktree-create.sh"' _ "$repo/sub" "$kit"
  [ "$status" -eq 0 ]
  is "$(tail -1 <<<"$output")" "$HOME/worktrees/agent-1"
  [ -d "$HOME/worktrees/agent-1" ]
  is "$(jq -r '.[].path' "$ORCA_STUB/repos.json")" "$repo"
  grep -qx -- "worktree create --repo id:repo-1 --name agent-1 --parent-worktree active --setup run --json" "$ORCA_STUB/calls"
}

@test "a repo Orca already knows is not added again" {
  echo "[{\"id\": \"repo-9\", \"path\": \"$repo\"}]" > "$ORCA_STUB/repos.json"
  run bash -c 'jq -n --arg cwd "$1" "{name: \"agent-2\", cwd: \$cwd}" | "$2/hooks/worktree-create.sh"' _ "$repo" "$kit"
  [ "$status" -eq 0 ]
  if grep "^repo add" "$ORCA_STUB/calls"; then return 1; fi
  grep -q -- "worktree create --repo id:repo-9 --name agent-2 " "$ORCA_STUB/calls"
}

@test "a clean subagent worktree with no commit is removed with its branch when the subagent ends" {
  subagent_worktree
  remove
  grep -qx -- "worktree rm --worktree id:repo-1::$tree --delete-branch --json" "$ORCA_STUB/calls"
}

@test "a subagent worktree with a commit is left in place" {
  subagent_worktree
  git -C "$tree" commit -q --allow-empty -m "feat: work"
  remove
  if grep "worktree rm" "$ORCA_STUB/calls"; then return 1; fi
}

@test "a subagent worktree with an untracked file is left in place" {
  subagent_worktree
  touch "$tree/notes.txt"
  remove
  if grep "worktree rm" "$ORCA_STUB/calls"; then return 1; fi
  is "$(grep -c "^worktree set" "$ORCA_STUB/calls" || true)" 0
}

@test "a subagent worktree with an ignored file found nowhere else is left in place" {
  echo ".env" > "$repo/.gitignore"
  git -C "$repo" add .gitignore
  git -C "$repo" commit -q -m "chore: ignore the env file"
  subagent_worktree
  echo "TOKEN=only-here" > "$tree/.env"
  remove
  if grep "worktree rm" "$ORCA_STUB/calls"; then return 1; fi
}

@test "a subagent worktree whose base Orca does not know is left in place" {
  subagent_worktree
  jq 'del(.result.worktree.baseRef)' "$ORCA_STUB/current.json" > "$ORCA_STUB/current.new"
  mv "$ORCA_STUB/current.new" "$ORCA_STUB/current.json"
  remove
  if grep "worktree rm" "$ORCA_STUB/calls"; then return 1; fi
}
