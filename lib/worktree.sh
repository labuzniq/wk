# shellcheck shell=bash
rebuildable='|node_modules|.venv|venv|dist|build|.build|target|__pycache__|.pytest_cache|.ruff_cache|.mypy_cache|.next|.turbo|.DS_Store|'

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
