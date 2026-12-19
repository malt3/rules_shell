load("@rules_runfiles_group//runfiles_group:runfiles_group_analysis_test.bzl", "runfiles_group_analysis_test")
load("//shell:sh_binary.bzl", "sh_binary")
load("//shell:sh_library.bzl", "sh_library")
load("//shell:sh_test.bzl", "sh_test")
load(":data_fixture.bzl", "described_fixture", "fixture_describer", "opaque_fixture")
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

[runfiles_group_analysis_test(
    name = name + "_groups_test",
    binaries = [":" + name],
    expected_executable_group = "@@//tests/runfiles_groups:" + name,
    overlapping_group_behavior = "error",
) for name in [
    "bin",
    "runtime_test",
    "plain",
    "repeated_source",
]]

[membership_test(
    name = name + "_membership_test",
    forwarded = ["greeting.sh"],
    subject = ":" + name,
) for name in [
    "bin",
    "runtime_test",
]]

membership_test(
    name = "repeated_source_membership_test",
    subject = ":repeated_source",
)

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
)

alias(
    name = "opaque_alias",
    actual = ":opaque",
)
