"""Foreign dependencies whose outputs, default and data runfiles differ."""

load("@rules_runfiles_group//runfiles_group:describe.bzl", "describe")
load("//shell:sh_info.bzl", "ShInfo")

def _impl(ctx):
    files = []
    for suffix in ["output", "default", "runtime"]:
        f = ctx.actions.declare_file(ctx.label.name + "." + suffix)
        ctx.actions.write(f, suffix)
        files.append(f)
    result = [DefaultInfo(
        files = depset([files[0]]),
        default_runfiles = ctx.runfiles(files = [files[1]]),
        data_runfiles = ctx.runfiles(files = [files[2]], symlinks = {"lookup/" + ctx.label.name: files[2]}),
    )]

    # Wrappers may forward ShInfo from another rule but supply new runfiles.
    if hasattr(ctx.attr, "forward_info_from"):
        result.append(ctx.attr.forward_info_from[ShInfo])
    return result

def _describe(target, ctx):
    return describe.node(add = [describe.entry(name = ctx.label, content = target[DefaultInfo].default_runfiles)])

fixture_describer = describe.make_describer_rule(describe = _describe)
opaque_fixture = rule(implementation = _impl)
described_fixture = rule(
    implementation = _impl,
    attrs = {
        "forward_info_from": attr.label(mandatory = True, providers = [ShInfo]),
        "_aspect_rule_hints": attr.label_list(default = [":fixture_description"]),
    },
)
