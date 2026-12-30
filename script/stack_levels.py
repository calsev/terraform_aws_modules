"""Order Terraform stacks offline using their S3 remote-state dependencies."""

import argparse
import sys
from collections.abc import Callable, Iterator
from functools import cache
from graphlib import CycleError, TopologicalSorter
from pathlib import Path
from typing import cast

import hcl2
import stack_layout
from hcl2.postlexer import PostLexer
from hcl2.query import AttributeView, BlockView, DocumentView
from hcl2.rules.abstract import LarkElement
from hcl2.rules.containers import (
    ObjectElemKeyExpressionRule,
    ObjectElemKeyRule,
    ObjectRule,
)
from hcl2.rules.expressions import ExprTermRule
from hcl2.rules.literal_rules import IdentifierRule
from hcl2.rules.strings import StringPartRule, StringRule
from hcl2.utils import process_escape_sequences
from lark import Lark, Token, Tree


class LevelsError(Exception):
    pass


def _expression(node: LarkElement) -> LarkElement:
    while isinstance(node, ExprTermRule):
        node = node.expression
    return node


def _attribute(block: BlockView, name: str) -> LarkElement | None:
    view = block.attribute(name)
    return _expression(view.value_node.raw) if isinstance(view, AttributeView) else None


def _literal(node: LarkElement | None) -> str | None:
    """Read a quoted string with no interpolation or template directives."""
    if not isinstance(node, StringRule):
        return None
    parts: list[str] = []
    for part in cast(list[StringPartRule], node.string_parts):
        content = cast(LarkElement, part.content)
        match content.lark_name():
            case "STRING_CHARS":
                parts.append(process_escape_sequences(cast(str, content.serialize())))
            case "ESCAPED_INTERPOLATION":
                parts.append("${")
            case "ESCAPED_DIRECTIVE":
                parts.append("%{")
            case _:
                return None
    return "".join(parts)


def _remote_state_key(block: BlockView) -> str | None:
    config = _attribute(block, "config")
    if not isinstance(config, ObjectRule):
        return None
    for entry in config.elements:
        # The parser also returns expression keys, which its annotation omits.
        field = cast(ObjectElemKeyRule | ObjectElemKeyExpressionRule, entry.key)
        if isinstance(field, ObjectElemKeyRule):
            name = field.value
            label = (
                name.serialize() if isinstance(name, IdentifierRule) else _literal(name)
            )
            if label == "key":
                return _literal(_expression(cast(LarkElement, entry.expression)))
    return None


@cache
def _syntax_parser() -> Lark:
    """python-hcl2's own grammar without its position tracking, half of its parse time."""
    return Lark.open(
        "hcl2.lark", rel_to=hcl2.__file__, parser="lalr", postlex=PostLexer()
    )


def _values(tree: Tree[Token]) -> Iterator[str]:
    return (str(token) for token in tree.scan_values(lambda _: True))


def _blocks(body: Tree[Token]) -> Iterator[tuple[str, Tree[Token]]]:
    """Each block directly in a syntax tree's body, with its type."""
    for node in body.children:
        if isinstance(node, Tree) and node.data == "block":
            yield next(_values(node)), node


def _has_graph_input(tree: Tree[Token]) -> bool:
    """Whether a file can hold a backend key, a remote state or a module call."""
    for kind, block in _blocks(cast(Tree[Token], tree.children[0])):
        if kind == "module":
            return True
        if kind == "data" and "terraform_remote_state" in _values(block):
            return True
        if kind == "terraform" and "backend" in _values(block):
            return True
    return False


def _read_document(tf: Path) -> DocumentView | None:
    """The file's document, or None for one that cannot contribute to the graph.

    Every file's syntax is checked. Building the document costs as much again, so only
    files with graph input get one, and files with template directives, whose missing
    `endif` or `endfor` only that step reports.
    """
    try:
        text = tf.read_text()
        # The newline is python-hcl2's own workaround: its grammar cannot match the end
        # of the file.
        tree = _syntax_parser().parse(text + "\n")
        if "%{" not in text and not _has_graph_input(tree):
            return None
        # Inspect only the relevant nodes. Unrelated expressions need no serialization.
        return DocumentView(hcl2.transform(tree))
    except Exception as e:
        raise LevelsError(f"{tf}: cannot read HCL: {e}") from e


def stack_reads(
    stack_dir: Path,
    read_document: Callable[[Path], DocumentView | None] = _read_document,
) -> tuple[str | None, list[str]]:
    """The root backend key and remote-state keys from the stack and its local calls."""
    stack_dir = stack_dir.resolve()
    backend: str | None = None
    reads: list[str] = []
    pending = [stack_dir]
    seen = {stack_dir}
    while pending:
        directory = pending.pop()
        for tf in sorted(directory.glob("*.tf")):
            doc = read_document(tf)
            if doc is None:
                continue
            if directory == stack_dir:
                for terraform in doc.blocks("terraform"):
                    for s3 in terraform.blocks("backend", "s3"):
                        key = _literal(_attribute(s3, "key"))
                        if key is None:
                            raise LevelsError(
                                f"{tf}: backend key is not a string literal"
                            )
                        backend = key
            for data in doc.blocks("data", "terraform_remote_state"):
                key = _remote_state_key(data)
                if key is None:
                    raise LevelsError(
                        f"{tf}: remote state {data.name_labels[-1]}: key is not a string literal"
                    )
                reads.append(key)
            for module in doc.blocks("module"):
                source = _literal(_attribute(module, "source"))
                if source is None or not source.startswith(("./", "../")):
                    continue
                child = (directory / source).resolve()
                if not child.is_dir():
                    raise LevelsError(f"{tf}: local module {source} does not exist")
                if child not in seen:
                    seen.add(child)
                    pending.append(child)
    return backend, reads


def stack_graph(stack_root: Path) -> dict[str, set[str]]:
    """Each stack and the stacks whose remote state it reads."""
    stacks = stack_layout.list_stacks(stack_root)
    if not stacks:
        raise LevelsError(f"no stacks under {stack_root}")
    read_document = cache(_read_document)
    found: dict[str, tuple[str | None, list[str]]] = {}
    for stack in stacks:
        try:
            found[stack] = stack_reads(stack_root / stack, read_document)
        except LevelsError as e:
            raise LevelsError(f"{stack}: {e}") from e
    by_key: dict[str, str] = {}
    for stack, (backend, _) in found.items():
        if backend is None:
            continue
        if backend in by_key:
            raise LevelsError(
                f"{stack}: backend key {backend} is also {by_key[backend]}'s"
            )
        by_key[backend] = stack
    graph: dict[str, set[str]] = {}
    for stack, (_, reads) in found.items():
        missing = sorted(k for k in reads if k not in by_key)
        if missing:
            raise LevelsError(
                f"{stack}: remote state key names no stack's backend:"
                f" {', '.join(missing)}"
            )
        graph[stack] = {by_key[k] for k in reads}
    return graph


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--stack-root",
        type=Path,
        default=Path("stack"),
        help="stack tree (default: stack)",
    )
    args = parser.parse_args()
    try:
        graph = stack_graph(args.stack_root)
        sorter = TopologicalSorter(
            {stack: sorted(reads) for stack, reads in graph.items()}
        )
        sorter.prepare()
    except LevelsError as error:
        print(f"stack_levels: {error}", file=sys.stderr)
        return 1
    except CycleError as error:
        print(f"stack_levels: cycle: {' -> '.join(error.args[1])}", file=sys.stderr)
        return 1
    level = 0
    while sorter.is_active():
        ready = sorted(sorter.get_ready())
        print(f"Level {level}")
        for stack in ready:
            reads = ", ".join(sorted(graph[stack])) or "none"
            print(f"  {stack}: {reads}")
        sorter.done(*ready)
        level += 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
