#!/usr/bin/env bash
set -euo pipefail
path=$(jq -r '.worktree_path')
worktree=$(orca worktree show --worktree "path:$path" --json | jq -c '.result.worktree')
id=$(jq -r '.id' <<<"$worktree")
base=$(jq -r '.baseRef' <<<"$worktree")

if [ -z "$(git -C "$path" status --porcelain)" ] && [ "$(git -C "$path" rev-list --count "$base..HEAD")" -eq 0 ]; then
  orca worktree rm --worktree "id:$id" --delete-branch --json >/dev/null
fi
