#!/usr/bin/env bash
set -eu
source "$(rlocation rules_shell/tests/runfiles_groups/greeting.sh)"
[[ "$(greet)" == "hello from rules_shell" ]]
[[ "$(cat "$(rlocation rules_shell/tests/runfiles_groups/generated.txt)")" == generated ]]
