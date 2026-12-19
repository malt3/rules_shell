load("@rules_python//python:py_binary.bzl", "py_binary")
load("//shell:sh_library.bzl", "sh_library")
load(":fixture.bzl", "initializer_test", "views", "views_describer")

py_binary(
    name = "supplier",
    srcs = ["supplier.py"],
    legacy_create_init = True,
)

views_describer(name = "description")

[views(
    name = name,
    data_supplies = data_supplies,
    supplier = ":supplier",
) for name, data_supplies in [
    ("native_data", True),
    ("native_default", False),
]]

[sh_library(
    name = name + "_library",
    data = [
        ":" + name,
        "sibling/module.py",
    ],
) for name in [
    "native_data",
    "native_default",
]]

initializer_test(
    name = "data_edge_keeps_its_initializer_supplier_test",
    native_data = ":native_data_library",
    native_default = ":native_default_library",
)
