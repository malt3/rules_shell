#!/usr/bin/env bash
set -eu
source "$(rlocation rules_shell/tests/runfiles_groups/greeting.sh)"
[[ "$(greet)" == "hello from rules_shell" ]]
for dep in opaque described; do
  base="rules_shell/tests/runfiles_groups/$dep"
  # Workspace-relative symlinks live under the consuming workspace's name.
  alias_path="$(cat "$(rlocation "$base.runtime")")"
  [[ "$(cat "$(rlocation "$alias_path")")" == "$alias_path" ]]
  output="$(rlocation "$base.output" || true)"
  if [[ "$1" == outputs ]]; then
    [[ "$(cat "$output")" == output ]]
  else
    [[ ! -e "$output" ]]
  fi
  [[ ! -e "$(rlocation "$base.default" || true)" ]]
done
[[ "$(cat "$(rlocation rules_shell/tests/runfiles_groups/generated.txt)")" == generated ]]
