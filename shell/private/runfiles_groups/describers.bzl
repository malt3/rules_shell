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

def _outputs_in_default(info):
    # Cheap sufficient conditions; avoid enumerating transitive runtime trees.
    return not info.files or (info.default_runfiles != None and info.files == info.default_runfiles.files)

def _library_input(ctx, dep):
    info = dep[DefaultInfo]
    if _is_shell(dep) or _outputs_in_default(info):
        return "forward"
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

def _can_forward_data(dep):
    info = dep[DefaultInfo]

    # Use the same group names even on runtime-only edges. A sh_library
    # reaching this target also includes its outputs. Forwarding only on the
    # direct edge could assign the same runtime paths to two different groups.
    return _is_shell(dep) or (info.data_runfiles == info.default_runfiles and _outputs_in_default(info))

def _described_data(ctx, dep):
    return "forward" if _can_forward_data(dep) else _data_runfiles(ctx, dep)

def _default_runfiles(ctx, dep):
    return describe.entry(name = dep.label, content = dep[DefaultInfo].default_runfiles or ctx.runfiles())

def _runtime_only(ctx, dep):
    info = dep[DefaultInfo]
    executable = info.files_to_run.executable

    # Bazel gives both source and generated file targets a singleton
    # FilesToRunProvider. A rule's executable must be created by that rule.
    if executable and (executable.is_source or executable.owner != dep.label):
        return describe.entry(name = dep.label, content = info.files)
    return describe.entry(name = dep.label, content = info.data_runfiles or ctx.runfiles())

def _described_runtime_only(ctx, dep):
    if _can_forward_data(dep):
        return "forward"
    return describe.entry(name = dep.label, content = dep[DefaultInfo].data_runfiles or ctx.runfiles())

def _executable(target, ctx):
    return _executable_node(target, ctx, _data_runfiles, _described_data)

def _executable_runtime_only(target, ctx):
    return _executable_node(target, ctx, _runtime_only, _described_runtime_only)

def _executable_node(target, ctx, data, described_data):
    # DefaultInfo.files contains the script, entrypoint and (on Windows) exe.
    # Shell toolchain files are action inputs and are never installed separately.
    # Take the script from srcs, once. A library may also expose it through
    # deps or data, by file label or by the rule that generated it.
    sources = {src.label: True for src in ctx.rule.attr.srcs if src[DefaultInfo].files}
    outputs = []
    generated = None
    for f in target[DefaultInfo].files.to_list():
        if f.owner == ctx.label:
            outputs.append(f)
        else:
            sources[f.owner] = True
            if not f.is_source:
                path = f.short_path.removeprefix("../" + f.owner.repo_name + "/")
                name = path.removeprefix(f.owner.package + "/")

                # A declared output path need not be a legal Label.
                generated = (f.owner.repo_name, f.owner.package, name)

    # Only regroup at the executable. Libraries forward partials by reference.
    def _protect_script(partial, owner):
        label = partial.name

        # A foreign rule may name its script group independently of the
        # generating target. Keep its contribution with the launcher too.
        if label in sources or partial.contributor in sources:
            return {"name": owner}
        if generated and type(label) == "Label" and (label.repo_name, label.package, label.name) == generated:
            return {"name": owner}
        return None

    edges = [
        describe.merge_from("srcs", fallback = "synthesize", on_described = _library_input, regroup = _protect_script),
        describe.merge_from("deps", fallback = _default_runfiles, regroup = _protect_script),
        describe.merge_from("data", fallback = data, on_described = described_data, regroup = _protect_script),
    ]
    if ctx.rule.attr.use_bash_launcher:
        edges.append(describe.merge_from("_runfiles_dep", fallback = "synthesize"))

    return describe.node(
        add = [describe.entry(
            name = ctx.label,
            content = depset(outputs),
            rank = describe.RANK_EXECUTABLE,
            do_not_merge = True,
        )],
        merge_from = edges,
        executable_group = ctx.label,
    )

sh_library_describer = describe.make_describer_rule(describe = _library)
sh_executable_describer = describe.make_describer_rule(describe = _executable)
sh_executable_runtime_only_describer = describe.make_describer_rule(describe = _executable_runtime_only)
