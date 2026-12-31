"""Init Terraform stacks from one shared provider lock and a plugin cache.

Run from infrastructure/terraform with the infrastructure venv (the Makefile's init and
migrate targets do):

    python modules/script/tf_lock.py --stack-root stack stack/inf/dns stack/inf/net
    python modules/script/tf_lock.py --stack-root stack stack/inf/dns -- -migrate-state

For the stacks given, it:

1. Collects the providers every stack under stack/<group>/<name> requires, through the
   local modules each calls, always across all stacks so every stack locks the same
   versions. A non-local module source (registry, git, ...) is an error, since its
   providers cannot be read and would be left out of the lock.
2. Resolves them in a persistent resolve directory: writes their combined
   `required_providers`, runs `terraform init -upgrade` there with the plugin cache, and
   runs the four-platform `terraform providers lock` only when the resolved versions or
   the provider set changed since its last run, so a run with nothing new upstream
   downloads nothing. Either command, when it fails, runs once more after a pause, since
   a provider download can fail in passing; a second failure stops the run before any
   stack is touched.
3. Copies that lock into each stack, just before its init, and runs a plain `terraform init` there (with any
   arguments after `--`), one stack after another, attached to the terminal so prompts
   such as `-migrate-state`'s reach the operator. `init` installs from the cache and
   prunes the providers the stack does not use.
4. Rewrites each remaining lock block's `constraints` to the stack's own requirements,
   in Terraform's canonical form, keeping versions and hashes. (`init` keeps the copied
   constraints of a provider it finds already installed.)

The run stops at the first stack whose init fails and exits non-zero, naming it; that
stack keeps the copied, un-pruned shared lock, and later stacks are left untouched.

The plugin cache is `$TF_PLUGIN_CACHE_DIR`, else ~/.terraform.d/plugin-cache; the
resolve directory is `$TF_LOCK_RESOLVE_DIR`, else ~/.terraform.d/lock-resolve. Terraform
does not support concurrent use of a plugin cache, so a run holds an OS lock on each
directory (`<dir>.lock` beside it) from before it resolves until its last stack is done,
and other runs wait for it.

An init can query provider versions even when the lockfile pins the version and the
cache holds the package. `REGISTRY_DEFAULTS` gives retryable provider registry API
requests up to 3 attempts of 15 s each. Terraform defaults to 2 attempts of 10 s each.
An environment value for either `TF_REGISTRY_DISCOVERY_RETRY` or
`TF_REGISTRY_CLIENT_TIMEOUT` overrides its corresponding default.
"""

import argparse
import contextlib
import fcntl
import json
import os
import re
import shutil
import subprocess
import sys
from collections.abc import Generator, Iterable, Mapping
from dataclasses import dataclass
from pathlib import Path
from time import sleep
from typing import Protocol, cast

import stack_layout
from hcl2.query.attributes import AttributeView
from hcl2.query.body import DocumentView
from terraform_interrupt import run_terraform

LOCK_FILE = ".terraform.lock.hcl"
PLATFORMS = ("darwin_arm64", "darwin_amd64", "linux_amd64", "linux_arm64")
CACHE_ENV = "TF_PLUGIN_CACHE_DIR"
RESOLVE_ENV = "TF_LOCK_RESOLVE_DIR"
TF_HOME = ".terraform.d"  # under the home directory
# Terraform's registry retries and per-attempt timeout (s), for a slow registry
REGISTRY_DEFAULTS = {
    "TF_REGISTRY_DISCOVERY_RETRY": "2",
    "TF_REGISTRY_CLIENT_TIMEOUT": "15",
}
DEFAULT_REGISTRY = "registry.terraform.io"
BUILTIN_PREFIX = "terraform.io/builtin/"
# The pause (s) before a failed resolve command's one retry
RETRY_PAUSE_SECONDS = 10
RETRY_NOTICE = "failed in the resolve directory; retrying once"
# In the resolve directory: the lock as of the last `providers lock`, and the versions
# it holds
FULL_LOCK = "full.lock.hcl"
FULL_VERSIONS = "full.versions.json"

# Requirements: provider address -> the version constraint strings that apply to it
Requirements = dict[str, list[str]]


# --- Reading Terraform configuration ---------------------------------------------------

IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_-]*")
HEREDOC = re.compile(r"<<-?([A-Za-z_][A-Za-z0-9_-]*)[ \t]*\n")
# Quick test for files that can hold what we read, so the rest are not scanned
INTERESTING = re.compile(
    r"^[ \t]*(module|terraform|resource|data|ephemeral|provider)\b", re.MULTILINE
)


def _end_of_string(text: str, i: int) -> int:
    """`text[i]` opens a quoted string; the index just past its closing quote."""
    j = i + 1
    while j < len(text):
        if text.startswith(("$${", "%%{"), j):
            j += 3
        elif text.startswith(("${", "%{"), j):
            j = _end_of_group(text, j + 2)
        elif text[j] == "\\":
            j += 2
        elif text[j] == '"':
            return j + 1
        elif text[j] == "\n":
            break
        else:
            j += 1
    raise ValueError(f"unterminated string at offset {i}")


def _end_of_skippable(text: str, i: int) -> int | None:
    """The index past a string, comment or heredoc starting at `i`, if one does."""
    c = text[i]
    if c == '"':
        return _end_of_string(text, i)
    if c == "#" or text.startswith("//", i):
        end = text.find("\n", i)
        return len(text) if end < 0 else end
    if text.startswith("/*", i):
        end = text.find("*/", i + 2)
        if end < 0:
            raise ValueError(f"unterminated comment at offset {i}")
        return end + 2
    if text.startswith("<<", i) and (m := HEREDOC.match(text, i)):
        end = re.compile(rf"^[ \t]*{re.escape(m.group(1))}[ \t]*$", re.MULTILINE)
        if not (e := end.search(text, m.end())):
            raise ValueError(f"unterminated heredoc at offset {i}")
        return e.end()
    return None


def _end_of_group(text: str, i: int) -> int:
    """`i` is just inside an opening bracket; the index just past its closing one."""
    depth = 0
    while i < len(text):
        if (end := _end_of_skippable(text, i)) is not None:
            i = end
            continue
        c = text[i]
        if c in "{[(":
            depth += 1
        elif c in "}])":
            if depth == 0:
                return i + 1
            depth -= 1
        i += 1
    raise ValueError("unbalanced brackets")


def _end_of_value(text: str, i: int) -> int:
    """The end of an attribute's expression starting at `i`: its line's end."""
    while i < len(text):
        if (end := _end_of_skippable(text, i)) is not None:
            i = end
        elif text[i] in "{[(":
            i = _end_of_group(text, i + 1)
        elif text[i] == "\n":
            return i
        else:
            i += 1
    return i


@dataclass(frozen=True)
class Item:
    """A body's attribute (`labels` empty, `text` its expression) or block (`text` its
    body)."""

    kind: str  # "attribute" or "block"
    name: str
    labels: tuple[str, ...]
    text: str


def body_items(text: str) -> list[Item]:
    """The attributes and blocks directly in a body (or file)."""
    items: list[Item] = []
    i = 0
    while i < len(text):
        if text[i] in " \t\r\n":
            i += 1
            continue
        if (end := _end_of_skippable(text, i)) is not None:
            i = end
            continue
        if not (m := IDENT.match(text, i)):
            raise ValueError(f"unexpected {text[i]!r} at offset {i}")
        name, i = m.group(), m.end()
        while i < len(text) and text[i] in " \t":
            i += 1
        if text.startswith("=", i) and not text.startswith("==", i):
            end = _end_of_value(text, i + 1)
            items.append(Item("attribute", name, (), text[i + 1 : end].strip()))
            i = end
            continue
        labels: list[str] = []
        while True:
            while i < len(text) and text[i] in " \t":
                i += 1
            if text.startswith('"', i):
                end = _end_of_string(text, i)
                labels.append(json.loads(text[i:end]))
                i = end
            elif m := IDENT.match(text, i):
                labels.append(m.group())
                i = m.end()
            elif text.startswith("{", i):
                end = _end_of_group(text, i + 1)
                items.append(Item("block", name, tuple(labels), text[i + 1 : end - 1]))
                i = end
                break
            else:
                raise ValueError(f"unexpected text after {name!r} at offset {i}")
    return items


def _string_literal(expr: str) -> str | None:
    """The value of a plain quoted string, optionally followed by comments."""
    if not (m := re.match(r'"(?:[^"\\$%]|\\.|\$(?!\{)|%(?!\{))*"', expr)):
        return None
    i = m.end()
    while i < len(expr):
        if expr[i].isspace():
            i += 1
        elif expr.startswith(("#", "//", "/*"), i):
            end = _end_of_skippable(expr, i)
            assert end is not None
            i = end
        else:
            return None
    return json.loads(m.group())


def provider_address(source: str) -> str:
    """The full, lower-case address of a `required_providers` source."""
    parts = source.lower().split("/")
    if len(parts) == 2:
        parts.insert(0, DEFAULT_REGISTRY)
    if len(parts) != 3 or not all(parts):
        raise ValueError(f"bad provider source {source!r}")
    return "/".join(parts)


def required_providers(body: str) -> tuple[Requirements, dict[str, str]]:
    """A `required_providers` block's requirements and local-name/source mapping."""
    reqs: Requirements = {}
    sources: dict[str, str] = {}
    for item in body_items(body):
        if item.kind != "attribute":
            continue
        source, version = f"hashicorp/{item.name}", None
        if (legacy := _string_literal(item.text)) is not None:
            version = legacy  # name = "<constraint>", the pre-0.13 form
        else:
            view = DocumentView.parse(f"x = {item.text}\n").attribute("x")
            value = view.value if isinstance(view, AttributeView) else None
            if not isinstance(value, dict):
                raise ValueError(f"cannot read required provider {item.name!r}")
            fields = cast(dict[str, str], value)  # strings keep their quotes
            if "source" in fields:
                source = json.loads(fields["source"])
            if "version" in fields:
                version = json.loads(fields["version"])
        address = provider_address(source)
        sources[item.name] = address
        if not address.startswith(BUILTIN_PREFIX):
            reqs.setdefault(address, []).extend([version] if version else [])
    return reqs, sources


def merge(into: Requirements, reqs: Mapping[str, Iterable[str]]) -> None:
    for address, constraints in reqs.items():
        into.setdefault(address, []).extend(constraints)


class ConfigReader:
    """Reads explicit and implicit provider requirements through local child modules,
    caching each module directory's requirements."""

    def __init__(self) -> None:
        self._dirs: dict[Path, Requirements] = {}

    def requirements(self, directory: Path) -> Requirements:
        directory = directory.resolve()
        if (known := self._dirs.get(directory)) is not None:
            return known
        self._dirs[directory] = {}  # a module calling itself adds nothing
        reqs: Requirements = {}
        sources: dict[str, str] = {}
        blocks: list[tuple[Path, Item]] = []
        for tf in sorted(directory.glob("*.tf")):
            text = tf.read_text()
            if not INTERESTING.search(text):
                continue
            try:
                items = body_items(text)
            except ValueError as e:
                raise ValueError(f"{tf}: {e}") from None
            for item in items:
                if item.kind != "block":
                    continue
                blocks.append((tf, item))
                if item.name == "terraform":
                    for sub in body_items(item.text):
                        if sub.kind == "block" and sub.name == "required_providers":
                            declared, local_sources = required_providers(sub.text)
                            merge(reqs, declared)
                            sources.update(local_sources)
        # Declarations apply across the whole module, regardless of file order.
        for tf, item in blocks:
            if item.name == "module":
                source = next(
                    (
                        _string_literal(a.text)
                        for a in body_items(item.text)
                        if a.kind == "attribute" and a.name == "source"
                    ),
                    None,
                )
                if source is None:
                    raise ValueError(f"{tf}: module {item.labels} has no source")
                if not source.startswith(("./", "../")):
                    raise ValueError(
                        f"{tf}: module {' '.join(map(json.dumps, item.labels))} has the "
                        f"non-local source "
                        f"{source!r}; only ./ and ../ module sources can be read for "
                        "the shared lock"
                    )
                merge(reqs, self.requirements(directory / source))
            elif item.name in ("resource", "data", "ephemeral", "provider"):
                local = item.labels[0].split("_", 1)[0]
                if item.name == "provider":
                    local = item.labels[0]
                else:
                    for attribute in body_items(item.text):
                        if (
                            attribute.kind == "attribute"
                            and attribute.name == "provider"
                        ):
                            # The meta-argument is a static local name, optionally
                            # followed by a configuration alias (e.g. github.read).
                            reference = (
                                _string_literal(attribute.text) or attribute.text
                            )
                            if not (m := IDENT.match(reference)):
                                raise ValueError(f"{tf}: invalid provider reference")
                            local = m.group()
                            break
                address = sources.get(local)
                if address is None:
                    address = (
                        f"{BUILTIN_PREFIX}terraform"
                        if local == "terraform"
                        else provider_address(f"hashicorp/{local}")
                    )
                if not address.startswith(BUILTIN_PREFIX):
                    reqs.setdefault(address, [])
        self._dirs[directory] = reqs
        return reqs


def all_stacks(stack_root: Path) -> list[Path]:
    """Every stack: stack/<group>/<name> directories with Terraform files."""
    return [stack_root / stack for stack in stack_layout.list_stacks(stack_root)]


# --- Version constraints in Terraform's canonical lock file form -----------------------

CONSTRAINT = re.compile(
    r"\s*(>=|<=|!=|~>|>|<|=)?\s*(\d+)(?:\.(\d+))?(?:\.(\d+))?"
    r"(?:-([0-9A-Za-z.-]+))?(?:\+([0-9A-Za-z.-]+))?\s*"
)
# Terraform's order for operators on the same version (providerreqs/version.go)
OPERATOR_PRIORITY = {
    ">": 1,
    ">=": 2,
    "=": 3,
    "~>3": 4,
    "~>2": 5,
    "<=": 6,
    "<": 7,
    "!=": 8,
}


@dataclass(frozen=True)
class Selection:
    """One term of a constraint; `op` "~>3" and "~>2" are `~>` with three and two
    version parts, which Terraform keeps apart."""

    op: str
    version: tuple[int, int, int]
    prerelease: str
    metadata: str

    def text(self) -> str:
        major, minor, patch = self.version
        prefix = {"=": "", "~>3": "~> ", "~>2": "~> "}.get(self.op, f"{self.op} ")
        version = f"{major}.{minor}" if self.op == "~>2" else f"{major}.{minor}.{patch}"
        pre = f"-{self.prerelease}" if self.prerelease else ""
        meta = f"+{self.metadata}" if self.metadata else ""
        return f"{prefix}{version}{pre}{meta}"


def parse_constraint(constraint: str) -> list[Selection]:
    selections: list[Selection] = []
    for term in constraint.split(","):
        if not (m := CONSTRAINT.fullmatch(term)):
            raise ValueError(f"bad version constraint {constraint!r}")
        op, major, minor, patch, pre, meta = m.groups()
        op = op or "="
        if op == "~>":
            op = "~>3" if patch is not None else "~>2"
        version = (int(major), int(minor or 0), int(patch or 0))
        selections.append(Selection(op, version, pre or "", meta or ""))
    return selections


def _prerelease_key(pre: str) -> tuple[int, tuple[tuple[int, int, str], ...]]:
    """Semver precedence: a release sorts after its prereleases."""
    if not pre:
        return (1, ())
    return (
        0,
        tuple((0, int(p), "") if p.isdigit() else (1, 0, p) for p in pre.split(".")),
    )


def canonical_constraints(constraints: Iterable[str]) -> str:
    """The constraints as Terraform writes them in a lock file: every term with three
    version parts (two for a two-part `~>`), deduplicated and sorted."""
    selections = {s for c in constraints for s in parse_constraint(c)}
    ordered = sorted(
        selections,
        key=lambda s: (
            s.version,
            _prerelease_key(s.prerelease),
            s.metadata,
            OPERATOR_PRIORITY[s.op],
        ),
    )
    return ", ".join(s.text() for s in ordered)


# --- Lock files -----------------------------------------------------------------------

LOCK_BLOCK = re.compile(
    r'^provider "(?P<address>[^"]+)" \{\n'
    r"(?P<head>(?:  (?:version|constraints) +=[^\n]*\n)+)"
    r"(?P<rest>.*?)^\}\n",
    re.MULTILINE | re.DOTALL,
)
LOCK_VERSION = re.compile(r'^  version +=\s*"([^"]+)"$', re.MULTILINE)


def lock_versions(text: str) -> dict[str, str]:
    """Provider address -> locked version."""
    versions: dict[str, str] = {}
    for m in LOCK_BLOCK.finditer(text):
        if not (v := LOCK_VERSION.search(m.group("head"))):
            raise ValueError(f"lock block {m.group('address')} has no version")
        versions[m.group("address").lower()] = v.group(1)
    return versions


def normalize_lock(text: str, reqs: Requirements) -> str:
    """Set each block's `constraints` to the stack's requirements (none: no line), in
    Terraform's form, leaving everything else as it is."""

    def block(m: re.Match[str]) -> str:
        address = m.group("address")
        if not (v := LOCK_VERSION.search(m.group("head"))):
            raise ValueError(f"lock block {address} has no version")
        constraints = canonical_constraints(reqs.get(address.lower(), []))
        if constraints:
            head = f'  version     = "{v.group(1)}"\n  constraints = "{constraints}"\n'
        else:
            head = f'  version = "{v.group(1)}"\n'
        return f'provider "{address}" {{\n{head}{m.group("rest")}}}\n'

    return LOCK_BLOCK.sub(block, text)


def resolve_config(union: Requirements) -> str:
    """A configuration requiring every provider in `union`."""
    lines = ["terraform {", "  required_providers {"]
    for address in sorted(union):
        _, namespace, name = address.split("/")
        # Local names allow letters, digits and dashes
        local = re.sub(r"[^a-z0-9-]", "-", f"{namespace}-{name}").strip("-")
        version = canonical_constraints(union[address])
        source = address.removeprefix(f"{DEFAULT_REGISTRY}/")
        fields = f'source = "{source}"' + (
            f', version = "{version}"' if version else ""
        )
        lines.append(f"    {local} = {{ {fields} }}")
    lines += ["  }", "}", ""]
    return "\n".join(lines)


def needs_platform_lock(
    previous: Mapping[str, str] | None, current: Mapping[str, str]
) -> bool:
    """Whether `providers lock` must run: the versions or provider set changed since
    it last ran (or it never did)."""
    return previous is None or dict(previous) != dict(current)


# --- Running Terraform -----------------------------------------------------------------


class Ops(Protocol):
    def terraform(self, args: list[str], cwd: Path, env: Mapping[str, str]) -> int:
        """Run terraform, attached to this process's terminal; its exit code."""
        ...


class RealOps:
    def terraform(self, args: list[str], cwd: Path, env: Mapping[str, str]) -> int:
        return run_terraform(
            subprocess.run, ["terraform", *args], cwd=cwd, env=dict(env)
        ).returncode


def cache_dir(env: Mapping[str, str]) -> Path:
    """The plugin cache directory, made and resolved to its canonical path."""
    home = Path(env.get("HOME") or Path.home())
    cache = Path(env.get(CACHE_ENV) or home / TF_HOME / "plugin-cache").expanduser()
    cache.mkdir(parents=True, exist_ok=True)
    return cache.resolve()


def shared_dirs(env: Mapping[str, str]) -> tuple[Path, Path]:
    """The plugin cache and resolve directories, made and resolved to canonical
    paths."""
    home = Path(env.get("HOME") or Path.home())
    resolve = Path(env.get(RESOLVE_ENV) or home / TF_HOME / "lock-resolve").expanduser()
    resolve.mkdir(parents=True, exist_ok=True)
    cache, resolve = cache_dir(env), resolve.resolve()
    if cache == resolve or cache in resolve.parents or resolve in cache.parents:
        raise ValueError(f"{CACHE_ENV} ({cache}) and {RESOLVE_ENV} ({resolve}) overlap")
    return cache, resolve


@contextlib.contextmanager
def dir_locks(dirs: Iterable[Path]) -> Generator[None]:
    """Hold an exclusive OS lock on `<dir>.lock` beside each directory, waiting for
    other holders. Taken in sorted order so two runs cannot deadlock; the OS releases
    them when the process exits."""
    with contextlib.ExitStack() as held:
        for path in sorted({d.with_name(f"{d.name}.lock") for d in dirs}):
            f = held.enter_context(open(path, "a"))
            try:
                fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                print(f"tf_lock: waiting for {path}", file=sys.stderr, flush=True)
                fcntl.flock(f, fcntl.LOCK_EX)
        yield


def resolve_command(
    ops: Ops, args: list[str], resolve: Path, env: Mapping[str, str]
) -> None:
    """Run a command in the resolve directory, once more after a pause if it fails (a
    provider download can fail in passing); raise if it fails again."""
    if not ops.terraform(args, resolve, env):
        return
    step = f"terraform {' '.join(args[:2])}"
    print(
        f"tf_lock: {step} {RETRY_NOTICE} in {RETRY_PAUSE_SECONDS} s",
        file=sys.stderr,
        flush=True,
    )
    sleep(RETRY_PAUSE_SECONDS)
    if ops.terraform(args, resolve, env):
        raise RuntimeError(f"{step} failed in the resolve directory")


def resolve_lock(
    ops: Ops, resolve: Path, union: Requirements, env: Mapping[str, str]
) -> Path:
    """Resolve `union` in the resolve directory; the four-platform lock file."""
    (resolve / "main.tf").write_text(resolve_config(union))
    print(f"::: resolving providers in {resolve}", flush=True)
    resolve_command(
        ops, ["init", "-upgrade", "-input=false", "-backend=false"], resolve, env
    )
    current = lock_versions((resolve / LOCK_FILE).read_text())
    full, versions = resolve / FULL_LOCK, resolve / FULL_VERSIONS
    previous = json.loads(versions.read_text()) if versions.exists() else None
    if full.exists() and not needs_platform_lock(previous, current):
        return full
    platforms = [f"-platform={p}" for p in PLATFORMS]
    resolve_command(ops, ["providers", "lock", *platforms], resolve, env)
    versions.unlink(missing_ok=True)
    shutil.copyfile(resolve / LOCK_FILE, full)
    versions.write_text(json.dumps(lock_versions(full.read_text()), indent=2) + "\n")
    return full


def init_stack(
    ops: Ops,
    stack: Path,
    full_lock: Path,
    reqs: Requirements,
    init_args: list[str],
    env: Mapping[str, str],
) -> bool:
    """Copy the shared lock in, init, and normalize the lock's constraints."""
    lock = stack / LOCK_FILE
    shutil.copyfile(full_lock, lock)
    if ops.terraform(["init", *init_args], stack, env):
        return False
    lock.write_text(normalize_lock(lock.read_text(), reqs))
    return True


def run(
    stacks: list[Path],
    init_args: list[str],
    ops: Ops,
    env: Mapping[str, str],
    stack_root: Path,
) -> int:
    """Init `stacks`; the exit code."""
    available = {s.resolve() for s in all_stacks(stack_root)}
    if not available:
        raise ValueError(f"no stacks under {stack_root}")
    stacks = [s.resolve() for s in stacks]
    for s in stacks:
        if s not in available:
            raise ValueError(f"{s} is not a stack under {stack_root}")
    cache, resolve = shared_dirs(env)
    tf_env = {**REGISTRY_DEFAULTS, **env, CACHE_ENV: str(cache)}
    reader = ConfigReader()
    with dir_locks([cache, resolve]):
        union: Requirements = {}
        for s in sorted(available):
            merge(union, reader.requirements(s))
        full_lock = resolve_lock(ops, resolve, union, tf_env)
        for done, s in enumerate(stacks):
            print(f"::: init {s}", flush=True)
            if not init_stack(
                ops, s, full_lock, reader.requirements(s), init_args, tf_env
            ):
                print(
                    f"tf_lock: init failed in {s}; its {LOCK_FILE} is still the "
                    "un-pruned shared lock (compare with or restore it from git). "
                    f"Stopped after {done} of {len(stacks)} stacks; the rest were "
                    "not inited",
                    file=sys.stderr,
                )
                return 1
    return 0


def main(
    argv: list[str], ops: Ops | None = None, env: Mapping[str, str] | None = None
) -> int:
    split = argv.index("--") if "--" in argv else len(argv)
    parser = argparse.ArgumentParser(
        description="Init stacks from one shared provider lock and a plugin cache.",
        usage="%(prog)s --stack-root DIR STACK [STACK ...] [-- TERRAFORM_INIT_ARGS]",
    )
    parser.add_argument(
        "--stack-root", required=True, type=Path, help="full stack tree"
    )
    parser.add_argument("stacks", nargs="+", type=Path, help="stack directories")
    args = parser.parse_args(argv[:split])
    try:
        return run(
            args.stacks,
            argv[split + 1 :],
            ops or RealOps(),
            os.environ if env is None else env,
            args.stack_root,
        )
    except (RuntimeError, ValueError) as e:
        print(f"tf_lock: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
