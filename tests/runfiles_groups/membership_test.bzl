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

    # Artifact packagers can materialize the executable during the aspect,
    # before finalize() would hide duplicate entries by merging them.
    parts = info.owned.to_list() + info.shared.to_list()
    if len([part for part in parts if part.name == target.label]) != 1:
        errors.append("Expected one executable contribution before finalization.")
    if sorted([f.path for f in contents.get(target.label, [])]) != sorted([f.path for f in target[DefaultInfo].files.to_list()]):
        errors.append("Executable group must contain exactly the script and its launcher outputs.")
    for dep in ctx.attr.forwarded:
        if contents.get(dep.label) != dep[DefaultInfo].files.to_list():
            errors.append("Incorrect forwarded files for {}".format(dep.label))
    return [AnalysisTestResultInfo(success = not errors, message = "\n".join(errors))]

membership_test = rule(
    implementation = _impl,
    analysis_test = True,
    attrs = {
        "forwarded": attr.label_list(allow_files = True),
        "subject": attr.label(aspects = [runfiles_groups_identity_aspect]),
    },
)
