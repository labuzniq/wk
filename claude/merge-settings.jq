def add_missing($new): reduce $new[] as $x (.; if index([$x]) then . else . + [$x] end);

($fragment[0] | walk(if type == "string" then sub("__KIT__"; $kit) else . end)) as $wanted
| [$wanted.hooks[][].hooks[].command] as $kept
| def retired: type == "string" and startswith($kit + "/hooks/") and (. as $command | $kept | index($command) | not);
  .permissions.allow = ((.permissions.allow // []) | add_missing($wanted.permissions.allow))
| .skillOverrides |= ((. // {}) | with_entries(select(.key as $name | $skills | index($name) | not)))
| .hooks = ((.hooks // {}) | with_entries(
    (.value | map(
      if any(.hooks[]?; .command | retired)
      then (.hooks |= map(select(.command | retired | not))) | select(.hooks | length > 0)
      else . end)) as $groups
    | if $groups == .value then . elif ($groups | length) == 0 then empty else .value = $groups end))
| reduce ($wanted.hooks | to_entries[]) as $event (.;
    .hooks[$event.key] = ((.hooks[$event.key] // []) | add_missing($event.value)))
