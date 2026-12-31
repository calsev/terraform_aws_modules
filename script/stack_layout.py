"""Discover Terraform root modules in a stack tree."""

from pathlib import Path


def is_stack_dir(directory: Path) -> bool:
    return directory.is_dir() and any(directory.glob("*.tf"))


def list_stacks(stack_root: Path) -> list[str]:
    """Every `<group>/<name>`: a directory under stack/ holding `.tf` files."""
    return sorted(
        f"{d.parent.name}/{d.name}" for d in stack_root.glob("*/*") if is_stack_dir(d)
    )
