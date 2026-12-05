#!/usr/bin/env bats

# shellcheck disable=SC2154
load helpers

setup() {
  setup_home
  repo="$HOME/projects/demo"
  tree="$HOME/worktrees/task"
  project repo-1 "$repo" "$tree"
  cd "$HOME" || return 1
}

project() {
  new_repo "$2"
  git -C "$2" worktree add -q -b task "$3"
  git -C "$2" update-ref refs/remotes/origin/main main
  git -C "$2" remote add origin "https://github.com/someone/$(basename "$2").git"
  jq -c --arg id "$1" --arg path "$2" '. + [{id: $id, path: $path, kind: "git", displayName: ($path | split("/") | last)}]' "$ORCA_STUB/repos.json" > "$ORCA_STUB/repos.json.new"
  mv "$ORCA_STUB/repos.json.new" "$ORCA_STUB/repos.json"
  jq -n --arg id "$1" --arg repo "$2" --arg tree "$3" \
    '{result: {truncated: false, worktrees: [
      {id: "\($id)::main", path: $repo, branch: "refs/heads/main", isMainWorktree: true, displayName: "main"},
      {id: "\($id)::task", path: $tree, branch: "refs/heads/task", baseRef: "refs/remotes/origin/main", isMainWorktree: false, displayName: "task"}
    ]}}' > "$ORCA_STUB/list-$1.json"
}

list() {
  jq "$1" "$ORCA_STUB/list-repo-1.json" > "$ORCA_STUB/list.new"
  mv "$ORCA_STUB/list.new" "$ORCA_STUB/list-repo-1.json"
}

commit() { git -C "$tree" commit -q --allow-empty -m "feat: work"; }
merge() { git -C "$repo" merge -q --no-ff -m "merge task" task && git -C "$repo" update-ref refs/remotes/origin/main main; }
waited() { touch -t "$(date -v-15d +%Y%m%d%H%M)" "${1:-$tree}/.git"; }
pull_request() { jq -n --arg state "$1" --arg head "$2" '{state: $state, headRefOid: $head}' > "$GH_STUB/pr.json"; }

removed() { grep -qx -- "worktree rm --worktree id:${1:-repo-1}::task --json" "$ORCA_STUB/calls"; }
not_removed() {
  grep -q "^worktree list" "$ORCA_STUB/calls" || { echo "worktree-cleanup never listed the worktrees"; return 1; }
  if grep "worktree rm" "$ORCA_STUB/calls"; then return 1; fi
}

@test "a worktree whose branch is merged is removed, and its branch is kept" {
  commit
  merge
  waited
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  removed
  has "$output" "removed  demo/task: branch task holds no commit that is not in origin/main, and the worktree is 15 days old; the branch stays"
  has "$output" "worktree-cleanup: removed 1, kept 0"
  if grep -e "--delete-branch" -e "--force" "$ORCA_STUB/calls"; then return 1; fi
}

@test "a merged pull request counts as merged, without a merge commit and without a wait" {
  commit
  pull_request MERGED "$(git -C "$tree" rev-parse HEAD)"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  removed
  has "$output" "removed  demo/task: the pull request of branch task is merged; the branch stays"
}

@test "a new worktree with no commit of its own is kept for 14 days" {
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  not_removed
  has "$output" "kept     demo/task: branch task holds no commit that is not in origin/main; without a merged pull request it is removed 14 days after it was created, and it is 0 days old"
}

@test "a worktree with no commit of its own is removed once it is 14 days old" {
  waited
  "$kit/bin/wk" worktree-cleanup
  removed
}

@test "a branch that is not merged is kept" {
  commit
  waited
  run "$kit/bin/wk" worktree-cleanup
  not_removed
  has "$output" "kept     demo/task: branch task is not merged, and it has no pull request"
}

@test "a commit made after the pull request was merged keeps the worktree" {
  commit
  pull_request MERGED "$(git -C "$tree" rev-parse HEAD)"
  commit
  "$kit/bin/wk" worktree-cleanup
  not_removed
}

@test "an open pull request does not count as merged" {
  commit
  pull_request OPEN "$(git -C "$tree" rev-parse HEAD)"
  "$kit/bin/wk" worktree-cleanup
  not_removed
}

@test "a worktree with an untracked file is kept and reported" {
  commit
  merge
  waited
  touch "$tree/notes.txt"
  run "$kit/bin/wk" worktree-cleanup
  not_removed
  has "$output" "kept     demo/task: it has uncommitted or untracked files"
}

@test "a worktree with an uncommitted change is kept and reported" {
  echo one > "$tree/file.txt"
  git -C "$tree" add file.txt
  git -C "$tree" commit -q -m "feat: file"
  merge
  waited
  echo two > "$tree/file.txt"
  run "$kit/bin/wk" worktree-cleanup
  not_removed
  has "$output" "kept     demo/task: it has uncommitted or untracked files"
}

@test "the main checkout is never removed, also when Orca does not mark it" {
  list '.result.worktrees[0].isMainWorktree = false'
  commit
  merge
  waited
  "$kit/bin/wk" worktree-cleanup
  removed
  if grep "worktree rm --worktree id:repo-1::main" "$ORCA_STUB/calls"; then return 1; fi
}

@test "a worktree without a base ref is kept unless its pull request is merged" {
  list 'del(.result.worktrees[1].baseRef)'
  commit
  merge
  waited
  run "$kit/bin/wk" worktree-cleanup
  not_removed
  has "$output" "kept     demo/task: branch task is not merged, and it has no pull request"
  pull_request MERGED "$(git -C "$tree" rev-parse HEAD)"
  "$kit/bin/wk" worktree-cleanup
  removed
}

@test "the worktree the command runs in is kept" {
  commit
  merge
  waited
  mkdir "$tree/sub"
  cd "$tree/sub"
  run "$kit/bin/wk" worktree-cleanup
  not_removed
  has "$output" "kept     demo/task: this command runs inside it"
}

@test "a worktree whose folder is gone is kept and reported" {
  rm -rf "$tree"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  not_removed
  has "$output" "kept     demo/task: its folder $tree is missing"
}

@test "a worktree that git cannot read is kept and reported" {
  commit
  merge
  rm "$tree/.git"
  run "$kit/bin/wk" worktree-cleanup
  not_removed
  has "$output" "kept     demo/task: git cannot read $tree"
}

@test "the worktrees of every repo Orca knows are checked, from a folder outside any repo" {
  project repo-2 "$HOME/projects/other" "$HOME/worktrees/other-task"
  waited
  waited "$HOME/worktrees/other-task"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  removed repo-1
  removed repo-2
  has "$output" "removed  other/task:"
  has "$output" "worktree-cleanup: removed 2, kept 0"
}

@test "a repo whose worktrees Orca does not list is reported, and the other repos are still checked" {
  project repo-2 "$HOME/projects/other" "$HOME/worktrees/other-task"
  waited "$HOME/worktrees/other-task"
  echo '{"ok": false, "error": {"message": "repo_not_found"}}' > "$ORCA_STUB/list-repo-1.json"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 1 ]
  has "$output" "Orca did not list the worktrees of $repo, so none of them was checked"
  has "$output" "repo_not_found"
  removed repo-2
}

@test "a folder in Orca that is not a git repo is skipped" {
  jq -c '. + [{id: "folder-1", path: "/somewhere", kind: "folder"}]' "$ORCA_STUB/repos.json" > "$ORCA_STUB/repos.json.new"
  mv "$ORCA_STUB/repos.json.new" "$ORCA_STUB/repos.json"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  if grep "folder-1" "$ORCA_STUB/calls"; then return 1; fi
}

@test "an answer from Orca that is not a list of repos fails the run" {
  echo '{"not": "a list"}' > "$ORCA_STUB/repos.json"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 1 ]
  has "$output" "Orca did not list its repos, so no worktree was checked"
  lacks "$output" "removed 0"
}

@test "--dry-run removes nothing and says what would be removed" {
  commit
  merge
  waited
  run "$kit/bin/wk" worktree-cleanup --dry-run
  [ "$status" -eq 0 ]
  not_removed
  has "$output" "would remove  demo/task: branch task holds no commit"
  has "$output" "worktree-cleanup: would remove 1, kept 0"
}

@test "a run leaves no file of its own behind" {
  commit
  merge
  waited
  "$kit/bin/wk" worktree-cleanup --dry-run
  is "$(find "$state" -type f | wc -l | tr -d ' ')" 0
}

@test "when Orca refuses a removal, the worktree is reported as kept and the run fails" {
  commit
  merge
  waited
  echo "worktree is locked" > "$ORCA_STUB/rm-fails"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 1 ]
  has "$output" "kept     demo/task: Orca did not remove it: worktree is locked"
  has "$output" "worktree-cleanup: removed 0, kept 1"
}

@test "a list that Orca cut short is reported" {
  list '.result.truncated = true'
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 1 ]
  has "$output" "Orca listed only a part of the worktrees of $repo"
}

@test "when Orca is not running, nothing is removed and the run fails with the reason" {
  touch "$ORCA_STUB/down"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 1 ]
  has "$output" "Orca is not running"
  is "$(cat "$ORCA_STUB/calls")" "status --json"
}

@test "an unknown flag is refused" {
  run "$kit/bin/wk" worktree-cleanup --force
  [ "$status" -eq 2 ]
  has "$output" "usage: wk worktree-cleanup [--dry-run]"
}

@test "a worktree that holds an ignored file found nowhere else is kept and names the file" {
  echo ".env" > "$repo/.gitignore"
  git -C "$repo" add .gitignore
  git -C "$repo" commit -q -m "chore: ignore the env file"
  git -C "$tree" merge -q main
  merge
  waited
  echo "TOKEN=only-here" > "$tree/.env"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  has "$output" "it holds ignored files that exist nowhere else: .env"
  not_removed
}

@test "an ignored file that is a copy of the one in the main checkout, and a rebuildable folder, do not keep a worktree" {
  printf '.env\nnode_modules\n' > "$repo/.gitignore"
  git -C "$repo" add .gitignore
  git -C "$repo" commit -q -m "chore: ignore the env file"
  git -C "$tree" merge -q main
  merge
  waited
  echo "TOKEN=shared" > "$repo/.env"
  cp "$repo/.env" "$tree/.env"
  mkdir "$tree/node_modules"
  touch "$tree/node_modules/package.js"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  removed
}

@test "when GitHub cannot be asked, the worktree is kept, the reason is printed and the run fails" {
  commit
  touch "$GH_STUB/down"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 1 ]
  has "$output" "GitHub could not be asked about branch task: gh stand-in: error connecting to api.github.com"
  not_removed
}

@test "a branch with no pull request is kept and the run succeeds" {
  commit
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  has "$output" "branch task is not merged, and it has no pull request"
  not_removed
}

@test "a base that is a local branch is not trusted: only a merged pull request removes the worktree" {
  list '.result.worktrees[1].baseRef = "main"'
  commit
  merge
  waited
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  not_removed
}

@test "a worktree on no branch is kept" {
  commit
  git -C "$tree" checkout -q --detach
  list 'del(.result.worktrees[1].branch)'
  waited
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  has "$output" "it is on no branch"
  not_removed
}

@test "on GitLab a merged merge request with this commit as head removes the worktree" {
  git -C "$repo" remote set-url origin https://gitlab.example.com/someone/demo.git
  commit
  jq -n --arg head "$(git -C "$tree" rev-parse HEAD)" '[{state: "merged", sha: $head}]' > "$GH_STUB/merge-requests.json"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  removed
  grep -qx -- "mr list --merged --source-branch task --output json" "$GH_STUB/glab-calls"
}

@test "on GitLab a branch with no merged merge request, or with one for an older commit, is kept" {
  git -C "$repo" remote set-url origin https://gitlab.example.com/someone/demo.git
  commit
  echo '[]' > "$GH_STUB/merge-requests.json"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  has "$output" "it has no pull request"
  echo '[{"state": "merged", "sha": "0000000000000000000000000000000000000000"}]' > "$GH_STUB/merge-requests.json"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  has "$output" "no merged pull request has its newest commit as head"
  not_removed
}

@test "when GitLab cannot be asked, the worktree is kept and the run fails" {
  git -C "$repo" remote set-url origin https://gitlab.example.com/someone/demo.git
  commit
  touch "$GH_STUB/down"
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 1 ]
  has "$output" "GitLab could not be asked about branch task: glab stand-in: could not reach the GitLab host"
  not_removed
}

@test "a repo with no remote is kept without a failure" {
  git -C "$repo" remote remove origin
  commit
  run "$kit/bin/wk" worktree-cleanup
  [ "$status" -eq 0 ]
  has "$output" "it has no pull request"
  not_removed
}
