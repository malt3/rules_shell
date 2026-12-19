load("@bazel_features//:features.bzl", "bazel_features")
load("@rules_shell//shell:sh_binary.bzl", "sh_binary")
load("@rules_shell//shell:sh_library.bzl", "sh_library")
load("@rules_shell//shell:sh_test.bzl", "sh_test")

sh_library(
    name = "lib",
    srcs = ["lib.sh"],
    data = ["greeting.txt"],
    deps = ["@rules_shell//shell/runfiles"],
)

sh_binary(
    name = "bin",
    srcs = ["bin.sh"],
    deps = [
        ":lib",
        "@rules_shell//shell/runfiles",
    ],
)

sh_test(
    name = "test",
    srcs = ["test.sh"],
    data = [":bin"],
    deps = ["@rules_shell//shell/runfiles"],
)

# Native shell rules on Bazel 7 have no describer. On newer Bazel versions,
# exercise labels and workspace symlinks with rules_shell as an external repo.
bazel_features.rules._has_launcher_maker_toolchain and test_suite(
    name = "external_runfiles_groups_test",
    tests = [
        "@rules_shell//tests/runfiles_groups:bin_groups_test",
        "@rules_shell//tests/runfiles_groups:runtime_test",
    ],
)  # buildifier: disable=no-effect
