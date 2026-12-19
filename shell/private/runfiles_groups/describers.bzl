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

def _is_file(dep, info):
    # A singleton filegroup can expose the same executable as a file target
    # but have additional runfiles. Check the actual source or output label.
    executable = info.files_to_run.executable
    if not executable:
        return False
    if executable.is_source:
        return executable.owner == dep.label
    return executable.owner != dep.label and _is_generated_label(dep.label, _generated_path(executable))

def _output_delta(dep, data):
    # Shell rules already install all their outputs. Avoid walking their
    # transitive runfiles on every library edge.
    info = dep[DefaultInfo]
    files = info.files
    if not files or _is_file(dep, info) or _is_shell(dep):
        return None
    rf = info.data_runfiles if data else info.default_runfiles
    if not rf or not rf.files:
        return files
    if files == rf.files:
        return None
    outputs = files.to_list()
    executable = info.files_to_run.executable
    if executable and executable.owner == dep.label and outputs == [executable] and info.default_runfiles == rf:
        # Bazel includes a rule's own executable in its default runfiles.
        return None
    missing = {f: True for f in outputs}
    for f in rf.files.to_list():
        missing.pop(f, None)
        if not missing:
            return None
    return depset(missing.keys())

def _extra_outputs(deps, data = False, group = None):
    # Forward the dependency's runtime groups and claim just the outputs the
    # shell rule adds on this edge, such as a foreign executable's sidecars.
    entries = []
    for dep in deps:
        files = _output_delta(dep, data)
        if files:
            entries.append(describe.entry(name = group(dep.label) if group else dep.label, content = files))
    return entries

def _runfiles(dep, data):
    info = dep[DefaultInfo]

    # A file contributes on both flag settings. Materialize it on the edge
    # so a nested launcher can still identify the original script contributor.
    if _is_file(dep, info):
        return describe.entry(name = dep.label, content = info.files)
    rf = info.data_runfiles if data else info.default_runfiles
    if not rf or not (rf.files or rf.symlinks or rf.root_symlinks or rf.empty_filenames):
        return None
    return describe.entry(name = dep.label, content = rf)

def _default_runfiles(_ctx, dep):
    return _runfiles(dep, data = False)

def _data_runfiles(_ctx, dep):
    return _runfiles(dep, data = True)

def _links(links):
    # Ignore traversal order between distinct destinations, but preserve the
    # order of competing claims on any one path.
    by_path = {}
    for link in links.to_list():
        targets = by_path.setdefault(link.path, [])
        if not targets or targets[-1] != link.target_file:
            targets.append(link.target_file)
    return by_path

def _same_set(a, b):
    return a == b or {f: True for f in a.to_list()} == {f: True for f in b.to_list()}

def _same_empty_files(ctx, data, default):
    if data.empty_filenames or default.empty_filenames:
        return _same_set(data.empty_filenames, default.empty_filenames)

    # A Python supplier can be dormant until a sibling module joins the
    # tree. Test an unused package in analysis only, never in the payload.
    files = data.files.to_list()
    links = data.symlinks.to_list()
    if not files and not links:
        return True
    occupied = {f.short_path.partition("/")[0]: True for f in files}
    occupied.update({link.path.partition("/")[0]: True for link in links})
    for i in range(len(occupied) + 1):
        package = "_shell_probe_" + str(i)
        if package not in occupied:
            break
    target = files[0] if files else links[0].target_file
    probe = ctx.runfiles(symlinks = {package + "/module.py": target})
    return bool(data.merge(probe).empty_filenames) == bool(default.merge(probe).empty_filenames)

def _described_data(ctx, dep):
    info = dep[DefaultInfo]
    data = info.data_runfiles
    default = info.default_runfiles
    if data == default:
        return "forward"

    # Legacy rules may construct equivalent data and default trees separately.
    # A genuinely different view must be projected, including its aliases.
    if data and default and (
        _links(data.symlinks) == _links(default.symlinks) and
        _links(data.root_symlinks) == _links(default.root_symlinks) and
        _same_set(data.files, default.files) and
        _same_empty_files(ctx, data, default)
    ):
        return "forward"
    return _data_runfiles(ctx, dep)

def _generated_path(f):
    if f.is_source:
        return None

    # A declared output path need not be a legal Label.
    path = f.short_path.removeprefix("../" + f.owner.repo_name + "/")
    return (f.owner.repo_name, f.owner.package, path.removeprefix(f.owner.package + "/"))

def _is_generated_label(label, path):
    return path and type(label) == "Label" and (label.repo_name, label.package, label.name) == path

def _only_script(info, script):
    default = info.default_runfiles
    data = info.data_runfiles
    return (
        not (default and (default.files or default.symlinks or default.root_symlinks or default.empty_filenames)) and
        data and not (data.symlinks or data.root_symlinks or data.empty_filenames) and
        info.files.to_list() == [script] and
        data.files.to_list() == [script]
    )

def _shared_scripts(data, srcs = [], root_script = None, root = None):
    # Two direct launchers can claim the same script. Choose one owner
    # independently of edge order using their small output sets.
    if len(data) + len(srcs) < (1 if root else 2):
        return None, {}
    deps = data + srcs
    launchers = {root_script: [root]} if root else {}
    aliases = {}
    for dep in deps:
        if ShBinaryInfo in dep and getattr(dep[ShBinaryInfo], "_shell_runfiles_owner", None) == dep.label:
            for f in dep[DefaultInfo].files.to_list():
                if f.owner != dep.label:
                    launchers.setdefault(f, []).append(dep.label)
                    aliases[dep.label] = getattr(dep[ShBinaryInfo], "_shell_script_alias", None)
    if not launchers:
        return None, {}

    # A direct file edge can repeat a script too. Never move a wrapper's
    # entire runfiles or a foreign group's other contributions by name alone.
    owners = {f: root if f == root_script else min(labels) for f, labels in launchers.items()}
    script_outputs = {}
    for dep in deps:
        info = dep[DefaultInfo]
        f = info.files_to_run.executable
        if f in launchers and (_is_file(dep, info) or _only_script(info, f)):
            launchers[f].append(dep.label)
            aliases[dep.label] = dep.label
            script_outputs[dep.label] = owners[f]

    # A genrule can expose its output on a direct edge under the generating
    # rule's label. Check only actual script generators, and never redirect
    # a generator that also supplies other outputs or runtime content.
    generated = {f.owner: f for f in launchers if not f.is_source}
    for dep in deps:
        if dep.label in generated:
            script = generated[dep.label]
            if _only_script(dep[DefaultInfo], script):
                launchers[script].append(dep.label)
                script_outputs[dep.label] = owners[script]

    redirect = {}
    for f, labels in launchers.items():
        for label in labels:
            if label != owners[f]:
                redirect[label] = (owners[f], f.owner, _generated_path(f))

    def _regroup(partial, _owner):
        if partial.name in redirect and partial.contributor != None:
            owner, source, path = redirect[partial.name]
            if partial.contributor in (source, aliases.get(partial.name)) or _is_generated_label(partial.contributor, path):
                return {"name": owner}
        return None

    return (_regroup if redirect else None), script_outputs

def _library(_target, ctx):
    # A library always installs outputs, including on its data edges.
    attrs = ctx.rule.attr
    shared, script_outputs = _shared_scripts(attrs.data, attrs.srcs)

    # A filegroup's script on srcs may be added as an output, bypassing
    # regroup. Only redirect a wrapper verified to contain just that script.
    def _group(label):
        return script_outputs.get(label, label)

    return describe.node(
        add = _extra_outputs(attrs.srcs + attrs.deps, group = _group) + _extra_outputs(attrs.data, data = True),
        merge_from = [
            describe.merge_from("srcs", fallback = _default_runfiles, regroup = shared),
            describe.merge_from("deps", fallback = _default_runfiles),
            describe.merge_from("data", fallback = _data_runfiles, on_described = _described_data, regroup = shared),
        ],
    )

def _script_input(ctx, dep):
    # A script can be a generated output outside its generator's runfiles.
    # Materialize it on the edge so it keeps that generator as contributor
    # when two nested launchers use the same script.
    if not _output_delta(dep, data = False):
        return "forward"
    info = dep[DefaultInfo]
    return describe.entry(
        name = dep.label,
        content = describe.union(ctx, [info.files, info.default_runfiles or ctx.runfiles()]),
    )

def _executable(target, ctx):
    return _executable_node(target, ctx, include_outputs = True)

def _executable_runtime_only(target, ctx):
    return _executable_node(target, ctx, include_outputs = False)

def _executable_node(target, ctx, include_outputs):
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
            generated = _generated_path(f)

    shared, _ = _shared_scripts(ctx.rule.attr.data, root_script = ctx.rule.files.srcs[0], root = ctx.label)

    def _group(label):
        if label in sources:
            return ctx.label
        if _is_generated_label(label, generated):
            return ctx.label
        return label

    def _protect_script(partial, owner):
        # A foreign rule may name its script group independently of the
        # generating target. Keep its contribution with the launcher too.
        if _group(partial.contributor) == owner or _group(partial.name) == owner:
            return {"name": owner}
        return shared(partial, owner) if shared else None

    extra = _extra_outputs(ctx.rule.attr.data, data = True, group = _group) if include_outputs else []
    edges = [
        describe.merge_from("srcs", fallback = "synthesize", on_described = _script_input, regroup = _protect_script),
        describe.merge_from("deps", fallback = _default_runfiles, regroup = _protect_script),
        describe.merge_from("data", fallback = _data_runfiles, on_described = _described_data, regroup = _protect_script),
    ]
    if ctx.rule.attr.use_bash_launcher:
        edges.append(describe.merge_from("_runfiles_dep", fallback = "synthesize"))

    return describe.node(
        add = [describe.entry(
            name = ctx.label,
            content = depset(outputs),
            rank = describe.RANK_EXECUTABLE,
            do_not_merge = True,
        )] + extra,
        merge_from = edges,
        executable_group = ctx.label,
    )

sh_library_describer = describe.make_describer_rule(describe = _library)
sh_executable_describer = describe.make_describer_rule(describe = _executable)
sh_executable_runtime_only_describer = describe.make_describer_rule(describe = _executable_runtime_only)
