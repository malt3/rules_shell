#!/usr/bin/env bash
set -eu
source "$(rlocation rules_shell/tests/runfiles_groups/greeting.sh)"
[[ "$(greet)" == "hello from rules_shell" ]]
for dep in opaque described; do
  [[ "$(cat "$(rlocation "rules_shell/lookup/$dep")")" == runtime ]]
  base="rules_shell/tests/runfiles_groups/$dep"
  output="$(rlocation "$base.output" || true)"
  if [[ "$1" == outputs ]]; then
    [[ "$(cat "$output")" == output ]]
  else
    [[ ! -e "$output" ]]
  fi
  [[ ! -e "$(rlocation "$base.default" || true)" ]]
done
[[ "$(cat "$(rlocation rules_shell/tests/runfiles_groups/generated.txt)")" == generated ]]
