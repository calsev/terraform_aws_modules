from pathlib import Path
from typing import cast

import hcl2


def configured_plugins() -> dict[str, dict[str, str]]:
    config = Path(__file__).resolve().parents[1] / ".tflint.hcl"
    with config.open() as file:
        data = cast(
            dict[str, list[dict[str, dict[str, str]]]],
            hcl2.load(
                file,
                serialization_options=hcl2.SerializationOptions(
                    strip_string_quotes=True
                ),
            ),
        )
    return {
        name: settings for block in data["plugin"] for name, settings in block.items()
    }


if __name__ == "__main__":
    for name, settings in configured_plugins().items():
        print(name, settings["source"], settings["version"])
