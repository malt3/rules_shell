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

# The same script can name its output file or its generator.
sh_binary(
    name = "generated_inner",
    srcs = ["generated.sh"],
)

sh_binary(
    name = "nested_source",
    srcs = [":generate_script"],
    data = [":generated_inner"],
)

# The same generated script reaches two different launchers and a direct
# file edge. Both launchers must remain protected in either traversal order.
sh_binary(
    name = "generated_sibling",
    srcs = [":generate_script"],
    use_bash_launcher = True,
)

sh_library(
    name = "sibling_library",
    srcs = [":generated_sibling"],
    data = [":generated_inner"],
)

sh_binary(
    name = "siblings",
    srcs = ["main.sh"],
    data = [
        "generated.sh",
        ":generate_script",
        ":generated_inner",
        ":generated_sibling",
    ],
)

sh_binary(
    name = "siblings_via_library",
    srcs = ["main.sh"],
    deps = [":sibling_library"],
)

[membership_test(
    name = name + "_membership_test",
    launchers = [
        ":generated_inner",
        ":generated_sibling",
    ],
    subject = ":" + name,
) for name in [
    "siblings",
    "siblings_via_library",
]]

split_describer(name = "split_description")

# A script's original group can have a user-defined name.
split_fixture(
    name = "script",
    outputs = ["main.sh"],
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
    expected_executable_group = str(package_relative_label(":" + name)),
    overlapping_group_behavior = "error",
    require_describer = True,
) for name in [
    "bin",
    "runtime_test",
    "plain",
    "nested_source",
    "siblings",
    "siblings_via_library",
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
    "nested_source",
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
    outputs = ["greeting.sh"],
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
        str(package_relative_label(":split")),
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

# The data edge keeps both named runtime groups. The additional output
# appears only when Bazel installs it, including unconditionally via srcs.
_OUTPUT_GROUP = [str(package_relative_label(":with_output"))]

[runfiles_group_analysis_test(
    name = name + "_groups_test",
    binaries = [":" + name],
    expected_group_names = extra + [
        "part/greeting.sh",
        "part/main.sh",
        str(package_relative_label(":" + name)),
    ],
    overlapping_group_behavior = "error",
    require_describer = True,
) for name, extra in [
    (
        "output_projection",
        select({
            ":include_files_in_data": _OUTPUT_GROUP,
            "//conditions:default": [],
        }),
    ),
    ("repeated_projection", _OUTPUT_GROUP),
]]

# A singleton filegroup can supply the same script as a direct file label.
filegroup(
    name = "wrapped_script",
    srcs = ["greeting.sh"],
)

sh_binary(
    name = "wrapped_launcher",
    srcs = [":wrapped_script"],
)

sh_binary(
    name = "shared_wrapped_script",
    srcs = ["main.sh"],
    data = [
        ":library_overlap",
        ":wrapped_launcher",
    ],
)

sh_binary(
    name = "root_wrapped_script",
    srcs = ["greeting.sh"],
    data = [":wrapped_launcher"],
)

runfiles_group_analysis_test(
    name = "wrapped_script_has_one_owner_test",
    binaries = [
        ":root_wrapped_script",
        ":shared_wrapped_script",
    ],
    overlapping_group_behavior = "error",
    require_describer = True,
)

membership_test(
    name = "wrapped_script_preserves_launchers_test",
    launchers = [
        ":library_overlap",
        ":wrapped_launcher",
    ],
    subject = ":shared_wrapped_script",
)

# A singleton filegroup exposes a FilesToRunProvider executable like a file
# target, but its data and default runfiles can include additional files.
filegroup(
    name = "script_with_data",
    srcs = ["greeting.sh"],
    data = [":generated.txt"],
)

sh_test(
    name = "singleton_filegroup_runtime_test",
    srcs = ["filegroup.sh"],
    data = [":script_with_data"],
    use_bash_launcher = True,
)

sh_library(
    name = "singleton_filegroup_srcs",
    srcs = [":script_with_data"],
)

runfiles_group_analysis_test(
    name = "singleton_filegroup_keeps_data_test",
    binaries = [
        ":singleton_filegroup_runtime_test",
        ":singleton_filegroup_srcs",
    ],
    overlapping_group_behavior = "error",
    require_describer = True,
)

sh_binary(
    name = "wrapped_data_root",
    srcs = ["greeting.sh"],
    data = [":wrapped_script"],
)

sh_binary(
    name = "wrapped_data_sibling",
    srcs = ["main.sh"],
    data = [
        ":library_overlap",
        ":wrapped_script",
    ],
)

runfiles_group_analysis_test(
    name = "wrapped_data_script_has_one_owner_test",
    binaries = [
        ":wrapped_data_root",
        ":wrapped_data_sibling",
    ],
    overlapping_group_behavior = "error",
    require_describer = True,
)

sh_library(
    name = "wrapped_srcs_library",
    srcs = [":wrapped_script"],
    data = [":library_overlap"],
)

runfiles_group_analysis_test(
    name = "wrapped_library_source_has_one_owner_test",
    binaries = [":wrapped_srcs_library"],
    overlapping_group_behavior = "error",
    require_describer = True,
)
