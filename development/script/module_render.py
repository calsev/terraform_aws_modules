import os
import pathlib
import shutil
import sys
import typing

import jinja2
import typer

FRAGMENT_DIR = "development/module_fragments"
TEMPLATE_DIR = "development/modules"

loader = jinja2.FileSystemLoader(searchpath=".")
env = jinja2.Environment(loader=loader)


def conditional_lines(lines: list[tuple[str, bool]], **kwargs: typing.Any):
    return "\n".join(
        jinja2.Template(line).render(**kwargs) for line, include in lines if include
    )


env.filters["conditional_lines"] = conditional_lines


def tf_list(items: list[str], indent: int = 2) -> str:
    indent_space = "  " * indent
    bracket_space = "  " * (indent - 1)
    if not items:
        return "[]"
    return (
        "[\n"
        + "".join(f'{indent_space}"{item}",\n' for item in items)
        + f"{bracket_space}]"
    )


env.filters["tf_list"] = tf_list


def tf_map(map: dict[str, str], indent: int = 2) -> str:
    indent_space = "  " * indent
    bracket_space = "  " * (indent - 1)
    if not map:
        return "{}"
    return (
        "{\n"
        + "".join(f'{indent_space}{k} = "{v}"\n' for k, v in map.items())
        + f"{bracket_space}}}"
    )


env.filters["tf_map"] = tf_map


def discover_fragment_names() -> list[str]:
    names: list[str] = []
    for root, _, files in os.walk(FRAGMENT_DIR):
        for file in files:
            if file.endswith(".tf.in"):
                rel_path = os.path.relpath(os.path.join(root, file), FRAGMENT_DIR)
                names.append(rel_path[:-6].replace(os.sep, "_"))  # Strip `.tf.in`
    return names


def macro_imports() -> str:
    fragment_names = discover_fragment_names()
    import_lines = [
        f'{{% import "{FRAGMENT_DIR}/{frag}.tf.in" as {frag} %}}'
        for frag in fragment_names
    ]
    return "".join(import_lines)


def inject_imports_and_sanitize_content(
    global_import_str: str, raw_content: str
) -> str:
    safe_content = f"{global_import_str}{raw_content}"
    # Escape AWS templates
    safe_content = safe_content.replace("{##", "{% raw %}{##")
    safe_content = safe_content.replace("##}", "##}{% endraw %}")
    return safe_content


def compute_module_up(template_file: str) -> str:
    # Count how many path segments exist in the path relative to TEMPLATE_DIR
    rel_parts = pathlib.Path(template_file).parent.parts
    depth = len(rel_parts)
    return "/".join(".." for _ in range(depth)) or "."


def render_one_tf_module(global_import_str: str, template_file: str) -> str:
    with open(os.path.join(TEMPLATE_DIR, template_file), "r") as f:
        raw_content = f.read()
    safe_content = inject_imports_and_sanitize_content(
        global_import_str=global_import_str,
        raw_content=raw_content,
    )

    try:
        template = env.from_string(safe_content)
    except jinja2.exceptions.TemplateSyntaxError:
        print(safe_content)  # Display template to make debugging easier
        raise

    module_up = compute_module_up(template_file)
    template.globals["module_up"] = module_up
    print(
        f"Rendering template {template_file} with module_up = {module_up} and {template.globals['module_up']}"
    )

    rendered = template.render()
    return f"{rendered}\n" if rendered else ""


def ensure_all_files(
    out_root: str,
    root: str,
    files: list[str],
) -> None:
    # Copy standard files if missing
    for std_file in ["outputs", "versions"]:
        if files and f"{std_file}.tf.in" not in files:
            src_path = os.path.join(FRAGMENT_DIR, f"{std_file}.tf")
            rel_dir = os.path.relpath(root, TEMPLATE_DIR)
            dst_path = os.path.join(out_root, rel_dir, f"{std_file}.tf")
            os.makedirs(os.path.dirname(dst_path), exist_ok=True)
            print(f"Copying {std_file}.tf -> {dst_path}")
            shutil.copy2(src_path, dst_path)


def template_dirs() -> list[tuple[str, list[str]]]:
    # Every directory of each module's template tree with its files, in render order
    dirs: list[tuple[str, list[str]]] = []
    for module_dir in sorted(os.listdir(TEMPLATE_DIR)):
        abs_module_path = os.path.join(TEMPLATE_DIR, module_dir)
        if not os.path.isdir(abs_module_path) or module_dir.startswith("."):
            continue
        file_list = [(root, files) for root, _, files in os.walk(abs_module_path)]
        file_list.sort(key=lambda t: t[0])
        dirs.extend(file_list)
    return dirs


def expected_outputs(files: list[str]) -> set[str]:
    # The .tf files the render writes for a template directory, from its listing alone
    outputs = {file[:-6] + ".tf" for file in files if file.endswith(".tf.in")}
    if files:
        outputs.update(f"{std_file}.tf" for std_file in ["outputs", "versions"])
    return outputs


def find_stale_outputs(out_root: str) -> list[tuple[str, str]]:
    # .tf files directly in an output directory that no template there produces, such as
    # the output of a deleted or renamed template; subdirectories are not looked at
    stale: list[tuple[str, str]] = []
    for root, files in template_dirs():
        if not files:
            continue
        out_dir = os.path.join(out_root, os.path.relpath(root, TEMPLATE_DIR))
        if not os.path.isdir(out_dir):
            continue
        expected = expected_outputs(files)
        for name in sorted(os.listdir(out_dir)):
            path = os.path.join(out_dir, name)
            if (
                name.endswith(".tf")
                and name not in expected
                and (os.path.islink(path) or os.path.isfile(path))
            ):
                stale.append((path, os.path.join(root, f"{name}.in")))
    return stale


def render_all_tf_modules(
    out_root: str,
) -> None:
    # Check before writing anything: a failure after rendering would skip formatting and
    # leave raw renders over the formatted tracked files
    stale = find_stale_outputs(out_root)
    if stale:
        for path, template in stale:
            print(
                f"module_render: no template produces {path}: remove it, or add {template}",
                file=sys.stderr,
            )
        raise SystemExit(1)
    global_import_str = macro_imports()
    for root, files in template_dirs():
        rel_root = os.path.relpath(root, TEMPLATE_DIR)
        out_dir = os.path.join(out_root, rel_root)
        os.makedirs(out_dir, exist_ok=True)
        for file in sorted(files):
            if file.endswith(".tf.in"):
                rel_path = os.path.join(rel_root, file)
                output_path = os.path.join(
                    out_root,
                    rel_path[:-6] + ".tf",  # Strip `.tf.in`
                )
                rendered = render_one_tf_module(global_import_str, rel_path)
                os.makedirs(os.path.dirname(output_path), exist_ok=True)
                with open(output_path, "w") as f:
                    f.write(rendered)
        ensure_all_files(out_root, root, files)


def main(
    out_root: str = typer.Option(
        ".",
        "--out",
    ),
) -> None:
    render_all_tf_modules(**locals())


if __name__ == "__main__":
    typer.run(main)
