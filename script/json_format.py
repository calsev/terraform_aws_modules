"""
This script formats all JSON in a directory recursively.
It is used to format generated config files automatically after apply.
"""

import json
import os
import shutil

import typer


def format_json(file_path: str, no_fmt: bool = False) -> None:
    try:
        with open(file_path) as f:
            content = json.load(f)
        with open(file_path, "w") as f:
            json.dump(content, f, indent="  ")
            f.write("\n")
    except Exception as e:
        print(f"Error formatting {file_path}:\n{e}")


def format_dir(
    root_dir: str,
    no_fmt: bool = False,
) -> None:
    print(f"Formatting JSON in {root_dir}")
    file_names = sorted(os.listdir(root_dir))
    for file_name in file_names:
        file_path = os.path.join(root_dir, file_name)
        if os.path.isfile(file_path):
            if file_name.endswith(".raw.json"):
                print(f"  Copying and formatting {file_path}")
                formatted_path = file_path.replace(".raw.json", ".json")
                shutil.copyfile(file_path, formatted_path)
                format_json(formatted_path, no_fmt)
            elif not no_fmt and file_name.endswith(".json"):
                raw_path = file_path.replace(".json", ".raw.json")
                if os.path.exists(raw_path):
                    print(f"  Skipping {file_path}")
                else:
                    format_json(file_path, no_fmt)
        elif os.path.isdir(file_path) and not any(
            tag in file_name for tag in ["cache", ".git", ".terraform", "venv"]
        ):
            format_dir(file_path, no_fmt=no_fmt)


def main(
    no_fmt: bool = typer.Option(
        False,
    ),
    root_dir: str = typer.Option(
        ".",
    ),
) -> None:
    format_dir(**locals())


if __name__ == "__main__":
    typer.run(main)
