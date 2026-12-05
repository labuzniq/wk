# shellcheck shell=bash
rebuildable='|node_modules|.venv|venv|dist|build|.build|target|__pycache__|.pytest_cache|.ruff_cache|.mypy_cache|.next|.turbo|.terraform|.DS_Store|'

ignored_only_here() {
  local path="$1" primary="$2" listing entry name
  listing=$(git -C "$path" status --porcelain --ignored) || return 1
  while IFS= read -r entry; do
    [ -n "$entry" ] || continue
    name=$(basename "$entry")
    case "$rebuildable" in *"|$name|"*) continue ;; esac
    if [ -f "$path/$entry" ] && cmp -s "$path/$entry" "$primary/$entry"; then continue; fi
    echo "$entry"
  done < <(sed -n 's/^!! //p' <<<"$listing")
}

merged_on_forge() {
  local path="$1" branch="$2" head="$3" url answer
  url=$(git -C "$path" remote get-url origin 2>/dev/null) || { echo none; return 0; }
  case "$url" in
    *github.com[:/]*)
      if answer=$(cd "$path" && gh pr view "$branch" --json state,headRefOid --jq '.state + " " + .headRefOid' 2>&1); then
        if [ "$answer" = "MERGED $head" ]; then echo merged; else echo other; fi
      else
        case "$answer" in
          *"no pull requests found"*) echo none ;;
          *) echo "GitHub could not be asked about branch $branch: $answer"; return 1 ;;
        esac
      fi
      ;;
    *)
      if ! answer=$(cd "$path" && glab mr list --merged --source-branch "$branch" --output json 2>&1) || ! jq -e 'type == "array"' <<<"$answer" >/dev/null 2>&1; then
        echo "GitLab could not be asked about branch $branch: $answer"
        return 1
      fi
      jq -r --arg head "$head" 'if any(.[]; .sha == $head) then "merged" elif length == 0 then "none" else "other" end' <<<"$answer"
      ;;
  esac
}
