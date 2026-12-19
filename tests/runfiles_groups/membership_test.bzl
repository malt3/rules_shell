"""Checks the contents assigned to each shell group by the packaging aspect."""

load("@rules_runfiles_group//runfiles_group:identity_packager.bzl", "RunfilesGroupIdentityInfo", "runfiles_groups_identity_aspect")
load("@rules_runfiles_group//runfiles_group:packager.bzl", "packager")

def _impl(ctx):
    target = ctx.attr.subject
    info = target[RunfilesGroupIdentityInfo]
    groups = packager.finalize(ctx, info, packager.IDENTITY_OPS, binary = target)
    contents = {
        group.name: packager.runfiles(ctx, group.handle).files.to_list()
        for group in groups.groups
    }
    errors = []

    if not [g for g in groups.groups if g.name == target.label and g.do_not_merge]:
        errors.append("Executable group must be protected from merging.")
    if sorted([f.path for f in contents.get(target.label, [])]) != sorted([f.path for f in target[DefaultInfo].files.to_list()]):
        errors.append("Executable group must contain exactly the script and its launcher outputs.")
    for i, launcher in enumerate(ctx.attr.launchers):
        if not [g for g in groups.groups if g.name == launcher.label and g.do_not_merge]:
            errors.append("Nested launcher {} must stay protected.".format(launcher.label))

        # Only the first launcher owns the shared script.
        expected = [f for f in launcher[DefaultInfo].files.to_list() if not i or f.owner == launcher.label]
        if sorted([f.path for f in contents.get(launcher.label, [])]) != sorted([f.path for f in expected]):
            errors.append("Incorrect shared script ownership for {}".format(launcher.label))
    for dep in ctx.attr.forwarded:
        if contents.get(dep.label) != dep[DefaultInfo].files.to_list():
            errors.append("Incorrect forwarded files for {}".format(dep.label))
    return [AnalysisTestResultInfo(success = not errors, message = "\n".join(errors))]

membership_test = rule(
    implementation = _impl,
    analysis_test = True,
    attrs = {
        "forwarded": attr.label_list(allow_files = True),
        "launchers": attr.label_list(),
        "subject": attr.label(aspects = [runfiles_groups_identity_aspect]),
    },
)
