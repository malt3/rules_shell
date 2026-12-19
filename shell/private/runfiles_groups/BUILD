load(":describers.bzl", "sh_executable_describer", "sh_executable_runtime_only_describer", "sh_library_describer")

config_setting(
    name = "include_files_in_data",
    values = {"incompatible_always_include_files_in_data": "true"},
)

sh_executable_describer(name = "include_outputs")

sh_executable_runtime_only_describer(name = "runtime_only")

alias(
    name = "executable",
    actual = select({
        ":include_files_in_data": ":include_outputs",
        "//conditions:default": ":runtime_only",
    }),
    visibility = ["//visibility:public"],
)

sh_library_describer(
    name = "library",
    visibility = ["//visibility:public"],
)
