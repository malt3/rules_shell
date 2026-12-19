load("@rules_runfiles_group//runfiles_group:runfiles_group_analysis_test.bzl", "runfiles_group_analysis_test")
load("//shell:sh_binary.bzl", "sh_binary")
load("//shell:sh_library.bzl", "sh_library")
load("//shell:sh_test.bzl", "sh_test")
load(":data_fixture.bzl", "described_fixture", "fixture_describer", "opaque_fixture", "split_describer", "split_fixture")
load(":membership_test.bzl", "membership_test")

config_setting(
    name = "include_files_in_data",
    values = {"incompatible_always_include_files_in_data": "true"},
)

_OUTPUT_MODE = select({
    ":include_files_in_data": ["outputs"],
    "//conditions:default": ["runtime_only"],
})

sh_library(
    name = "lib",
    srcs = ["greeting.sh"],
)

sh_binary(
    name = "bin",
    srcs = ["main.sh"],
    args = _OUTPUT_MODE,
    data = [
        ":described",
        ":generated.txt",
        ":opaque_alias",
    ],
    use_bash_launcher = True,
    deps = [":lib"],
)

sh_test(
    name = "runtime_test",
    srcs = ["main.sh"],
    args = _OUTPUT_MODE,
    data = [
        ":described",
        ":generated.txt",
        ":opaque_alias",
    ],
    use_bash_launcher = True,
    deps = [":lib"],
)

sh_binary(
    name = "plain",
    srcs = ["greeting.sh"],
    data = [
        "greeting.sh",
        "main.sh",
    ],
)

sh_binary(
    name = "repeated_source",
    srcs = [":lib"],
    data = [":lib"],
    deps = [":lib"],
)

# Exercise the same file via different labels, including a generated script.
sh_binary(
    name = "library_overlap",
    srcs = ["greeting.sh"],
    deps = [":lib"],
)

genrule(
    name = "generate_script",
    srcs = ["greeting.sh"],
    outs = ["generated.sh"],
    cmd = "cp $< $@ && chmod +x $@",
)

sh_library(
    name = "generated_library",
    srcs = ["generated.sh"],
    deps = ["//shell/runfiles"],
)

sh_binary(
    name = "generated_overlap",
    srcs = [":generated_library"],
    data = [":generate_script"],
    use_bash_launcher = True,
)

split_describer(name = "split_description")

# A script's original group can have a user-defined name.
split_fixture(
    name = "script",
    export_parts = True,
    parts = ["main.sh"],
)

sh_binary(
    name = "foreign_script",
    srcs = [":script"],
    data = [":script"],
    use_bash_launcher = True,
)

[runfiles_group_analysis_test(
    name = name + "_groups_test",
    binaries = [":" + name],
    expected_executable_group = "@@//tests/runfiles_groups:" + name,
    overlapping_group_behavior = "error",
    require_describer = True,
) for name in [
    "bin",
    "runtime_test",
    "plain",
    "repeated_source",
    "library_overlap",
    "generated_overlap",
    "foreign_script",
]]

[membership_test(
    name = name + "_membership_test",
    forwarded = ["greeting.sh"],
    subject = ":" + name,
) for name in [
    "bin",
    "runtime_test",
]]

[membership_test(
    name = name + "_membership_test",
    subject = ":" + name,
) for name in [
    "repeated_source",
    "library_overlap",
    "generated_overlap",
    "foreign_script",
]]

fixture_describer(name = "fixture_description")

opaque_fixture(name = "opaque")

described_fixture(
    name = "described",
    forward_info_from = ":lib",
)

genrule(
    name = "generate",
    outs = ["generated.txt"],
    cmd = "echo generated > $@",
)

sh_library(
    name = "lib_with_data",
    data = [
        ":described",
        ":opaque",
    ],
)

sh_library(
    name = "lib_with_wrapper",
    srcs = [":described"],
)

runfiles_group_analysis_test(
    name = "library_data_groups_test",
    binaries = [
        ":lib_with_data",
        ":lib_with_wrapper",
    ],
    overlapping_group_behavior = "error",
    require_describer = True,
)

alias(
    name = "opaque_alias",
    actual = ":opaque",
)

# Both the file and its alias reach the binary through multiple parents.
split_fixture(
    name = "left",
    export_parts = True,
    parts = [
        "greeting.sh",
        "generated.txt",
    ],
)

split_fixture(
    name = "right",
    parts = [
        "main.sh",
        "generated.txt",
    ],
)

sh_library(
    name = "split_library",
    srcs = [":left"],
    data = [":right"],
)

sh_binary(
    name = "split",
    srcs = ["generated.sh"],
    data = [
        ":left",
        ":right",
    ],
    deps = [":split_library"],
)

runfiles_group_analysis_test(
    name = "split_groups_test",
    binaries = [":split"],
    expected_group_names = [
        "part/generated.txt",
        "part/greeting.sh",
        "part/main.sh",
        "@@//tests/runfiles_groups:split",
    ],
    overlapping_group_behavior = "error",
    require_describer = True,
)

split_fixture(
    name = "with_output",
    outputs = ["generated.txt"],
    parts = [
        "greeting.sh",
        "main.sh",
    ],
)

sh_binary(
    name = "output_projection",
    srcs = ["generated.sh"],
    data = [":with_output"],
)

sh_library(
    name = "with_output_library",
    srcs = [":with_output"],
)

# The library always adds the output, even on a runtime-only direct edge.
sh_binary(
    name = "repeated_projection",
    srcs = ["generated.sh"],
    data = [":with_output"],
    deps = [":with_output_library"],
)

runfiles_group_analysis_test(
    name = "output_projection_groups_test",
    binaries = [
        ":output_projection",
        ":repeated_projection",
    ],
    overlapping_group_behavior = "error",
    require_describer = True,
)
