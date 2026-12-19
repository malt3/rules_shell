# Copyright 2026 The Bazel Authors. All rights reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""rules_shell provider definitions."""

visibility("public")

ShInfo = provider(
    doc = "A provider for shell library rules.",
    fields = {"_shell_runfiles_owner": "Label of the shell rule that installs all outputs in default and data runfiles."},
)

ShBinaryInfo = provider(
    doc = "A provider for shell binary rules.",
    fields = {
        "_shell_runfiles_owner": "Label of the shell rule that installs all outputs in default and data runfiles.",
        "_shell_script_alias": "Input label of a script supplied through a wrapper without additional runfiles.",
    },
)
