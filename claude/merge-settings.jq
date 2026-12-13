def add_missing($new): reduce $new[] as $x (.; if index([$x]) then . else . + [$x] end);
def retired: type == "string" and startswith($kit + "/hooks/");

  .permissions.allow = ((.permissions.allow // []) - ["Bash(orca *)"] | add_missing($fragment[0].permissions.allow))
| .skillOverrides |= ((. // {}) | with_entries(select(.key as $name | $skills | index($name) | not)))
| if .hooks == null then . else .hooks |= with_entries(
    (.value | map(
      if any(.hooks[]?; .command | retired)
      then (.hooks |= map(select(.command | retired | not))) | select(.hooks | length > 0)
      else . end)) as $groups
    | if $groups == .value then . elif ($groups | length) == 0 then empty else .value = $groups end)
  end
