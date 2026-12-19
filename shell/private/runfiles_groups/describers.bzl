"""Opt-in packaging descriptions for the Starlark shell rules."""

load("@rules_runfiles_group//runfiles_group:describe.bzl", "describe")
load("//shell/private:providers.bzl", "ShBinaryInfo", "ShInfo")

def _is_shell(dep):
    # A wrapper can return our provider unchanged with different DefaultInfo.
    # Only its original owner guarantees that all outputs are in both runfiles.
    for provider_type in [ShInfo, ShBinaryInfo]:
        if provider_type in dep and getattr(dep[provider_type], "_shell_runfiles_owner", None) == dep.label:
            return True
    return False

def _library_input(ctx, dep):
    if _is_shell(dep):
        return "forward"
    info = dep[DefaultInfo]
    return describe.entry(
        name = dep.label,
        content = describe.union(ctx, [depset(transitive = [info.files]), info.default_runfiles or ctx.runfiles()]),
    )

def _library(_target, _ctx):
    # sh_library includes every dependency output, collecting data runfiles
    # from data and default runfiles from srcs and deps.
    return describe.node(merge_from = [
        describe.merge_from(attr, fallback = "synthesize", on_described = _library_input)
        for attr in ["srcs", "deps"]
    ] + [describe.merge_from("data", fallback = _data_runfiles, on_described = _described_data)])

def _data_runfiles(ctx, dep):
    info = dep[DefaultInfo]
    return describe.entry(
        name = dep.label,
        content = describe.union(ctx, [depset(transitive = [info.files]), info.data_runfiles or ctx.runfiles()]),
    )

def _described_data(ctx, dep):
    return "forward" if _is_shell(dep) else _data_runfiles(ctx, dep)

def _is_source(ctx, dep):
    return dep.label in [src.label for src in ctx.rule.attr.srcs]

def _default_runfiles(ctx, dep):
    if _is_source(ctx, dep):
        return None
    return describe.entry(name = dep.label, content = dep[DefaultInfo].default_runfiles or ctx.runfiles())

def _described_dep(ctx, dep):
    return None if _is_source(ctx, dep) else "forward"

def _executable_data(ctx, dep):
    if _is_source(ctx, dep):
        return None
    return _data_runfiles(ctx, dep)

def _described_executable_data(ctx, dep):
    if _is_source(ctx, dep):
        return None
    return _described_data(ctx, dep)

def _runtime_only(ctx, dep):
    if _is_source(ctx, dep):
        return None
    info = dep[DefaultInfo]
    executable = info.files_to_run.executable

    # Bazel gives both source and generated file targets a singleton
    # FilesToRunProvider. A rule's executable must be created by that rule.
    if executable and (executable.is_source or executable.owner != dep.label):
        return describe.entry(name = dep.label, content = info.files)
    return describe.entry(name = dep.label, content = info.data_runfiles or ctx.runfiles())

def _described_runtime_only(ctx, dep):
    if _is_source(ctx, dep):
        return None
    if _is_shell(dep):
        return "forward"
    return describe.entry(name = dep.label, content = dep[DefaultInfo].data_runfiles or ctx.runfiles())

def _executable(target, ctx):
    return _executable_node(target, ctx, describe.merge_from("data", fallback = _executable_data, on_described = _described_executable_data))

def _executable_runtime_only(target, ctx):
    return _executable_node(target, ctx, describe.merge_from("data", fallback = _runtime_only, on_described = _described_runtime_only))

def _executable_node(target, ctx, data):
    # DefaultInfo.files contains the script, entrypoint and (on Windows) exe.
    # Shell toolchain files are action inputs and are never installed separately.
    info = target[DefaultInfo]
    contents = ctx.runfiles(transitive_files = info.files)
    edges = [
        describe.merge_from("deps", fallback = _default_runfiles, on_described = _described_dep),
        data,
    ]
    if ctx.rule.attr.use_bash_launcher:
        edges.append(describe.merge_from("_runfiles_dep", fallback = "synthesize"))

    # Build one protected entry even when a source is repeated in deps or
    # data. Its outputs are already in info.files. Keep both kinds of runfiles
    # when applicable, including any data-only symlinks.
    data_labels = {dep.label: True for dep in ctx.rule.attr.data}
    for src in ctx.rule.attr.srcs:
        source = src[DefaultInfo]
        if source.default_runfiles:
            contents = contents.merge(source.default_runfiles)
        if src.label in data_labels and source.data_runfiles:
            contents = contents.merge(source.data_runfiles)

    return describe.node(
        add = [describe.entry(
            name = ctx.label,
            content = contents,
            rank = describe.RANK_EXECUTABLE,
            do_not_merge = True,
        )],
        merge_from = edges,
        executable_group = ctx.label,
    )

sh_library_describer = describe.make_describer_rule(describe = _library)
sh_executable_describer = describe.make_describer_rule(describe = _executable)
sh_executable_runtime_only_describer = describe.make_describer_rule(describe = _executable_runtime_only)
