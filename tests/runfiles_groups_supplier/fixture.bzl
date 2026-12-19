"""Two views with identical paths but different behavior when merged."""

load("@rules_runfiles_group//runfiles_group:describe.bzl", "describe")
load("@rules_runfiles_group//runfiles_group:packager.bzl", "packager")

def _views(ctx):
    supplier = ctx.attr.supplier[DefaultInfo].default_runfiles

    # Supply all existing initializers explicitly. Only a subsequent merge
    # with a sibling Python module can reveal the native supplier.
    native = supplier.merge(ctx.runfiles(symlinks = {
        path: ctx.executable.supplier
        for path in supplier.empty_filenames.to_list()
    }))
    plain = ctx.runfiles(
        transitive_files = native.files,
        symlinks = native.symlinks,
        root_symlinks = native.root_symlinks,
    )
    return [DefaultInfo(
        files = depset(),
        default_runfiles = plain if ctx.attr.data_supplies else native,
        data_runfiles = native if ctx.attr.data_supplies else plain,
    )]

def _describe(target, ctx):
    return describe.node(add = [describe.entry(name = ctx.label, content = target[DefaultInfo].default_runfiles)])

views_describer = describe.make_describer_rule(describe = _describe)
views = rule(
    implementation = _views,
    attrs = {
        "data_supplies": attr.bool(),
        "supplier": attr.label(executable = True, cfg = "target"),
        "_aspect_rule_hints": attr.label_list(default = [":description"]),
    },
)

def _initializer_test(ctx):
    errors = []
    for target, expected in [(ctx.attr.native_data, True), (ctx.attr.native_default, False)]:
        # Compare the actual merged trees. An isolated group cannot supply
        # the initializer of a module in another group.
        outputs = packager.plan(ctx, target).outputs
        tree = ctx.runfiles().merge_all([packager.runfiles(ctx, group) for group in outputs])
        actual = sorted(tree.empty_filenames.to_list())
        native = sorted(target[DefaultInfo].default_runfiles.empty_filenames.to_list())
        if bool(native) != expected or actual != native:
            errors.append("{} expected native initializers {}, got {}".format(target.label, native, actual))
    return [AnalysisTestResultInfo(success = not errors, message = "\n".join(errors))]

initializer_test = rule(
    implementation = _initializer_test,
    analysis_test = True,
    attrs = {
        "native_data": attr.label(aspects = [packager.aspect]),
        "native_default": attr.label(aspects = [packager.aspect]),
    },
)
