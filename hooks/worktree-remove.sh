#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=../lib/worktree.sh
. "$(dirname "$(readlink -f "$0")")/../lib/worktree.sh"
path=$(jq -r '.worktree_path')
worktree=$(orca worktree show --worktree "path:$path" --json | jq -c '.result.worktree')
id=$(jq -r '.id' <<<"$worktree")
base=$(jq -r '.baseRef // empty' <<<"$worktree")
primary=$(dirname "$(git -C "$path" rev-parse --path-format=absolute --git-common-dir)")

[ -n "$base" ] || exit 0
[ -z "$(git -C "$path" status --porcelain)" ] || exit 0
[ "$(git -C "$path" rev-list --count "$base..HEAD")" -eq 0 ] || exit 0
[ -z "$(ignored_only_here "$path" "$primary")" ] || exit 0
orca worktree rm --worktree "id:$id" --delete-branch --json >/dev/null
