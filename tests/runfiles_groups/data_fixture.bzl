"""Foreign dependencies with matching and distinct runfiles views."""

load("@rules_runfiles_group//runfiles_group:describe.bzl", "describe")
load("//shell:sh_info.bzl", "ShInfo")

def _impl(ctx):
    alias = "lookup/" + ctx.label.name
    files = []
    for suffix in ["output", "default", "runtime"]:
        f = ctx.actions.declare_file(ctx.label.name + "." + suffix)
        ctx.actions.write(f, ctx.workspace_name + "/" + alias if suffix == "runtime" else suffix)
        files.append(f)
    result = [DefaultInfo(
        files = depset([files[0]]),
        default_runfiles = ctx.runfiles(files = [files[1]]),
        data_runfiles = ctx.runfiles(files = [files[2]], symlinks = {alias: files[2]}),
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

def _part(ctx, f):
    return ctx.runfiles(files = [f], symlinks = {"alias/" + f.basename: f})

def _split_impl(ctx):
    # The two views have the same contents, independently assembled.
    return [DefaultInfo(
        files = depset(ctx.files.outputs),
        default_runfiles = ctx.runfiles().merge_all([_part(ctx, f) for f in ctx.files.parts]),
        data_runfiles = ctx.runfiles().merge_all([_part(ctx, f) for f in reversed(ctx.files.parts)]),
    )]

def _split_describe(_target, ctx):
    return describe.node(add = [
        describe.entry(name = "part/" + f.basename, content = _part(ctx, f))
        for f in ctx.rule.files.parts
    ])

split_describer = describe.make_describer_rule(describe = _split_describe)
split_fixture = rule(
    implementation = _split_impl,
    attrs = {
        "outputs": attr.label_list(allow_files = True),
        "parts": attr.label_list(allow_files = True),
        "_aspect_rule_hints": attr.label_list(default = [":split_description"]),
    },
)
