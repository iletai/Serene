#!/usr/bin/env python3
"""Render the An Niên app icon PNGs from the vector sources.

Sources live in App/Resources/AppIcon/ (app-icon.svg, -dark, -tinted); the
rendered 1024x1024 PNGs go into the AppIcon asset catalog. Requires
`rsvg-convert` (brew install librsvg).
"""

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIR = ROOT / "App" / "Resources" / "AppIcon"
OUTPUT_DIR = ROOT / "App" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset"

VARIANTS = [
    ("app-icon.svg", "AppIcon-1024.png"),
    ("app-icon-dark.svg", "AppIcon-1024-dark.png"),
    ("app-icon-tinted.svg", "AppIcon-1024-tinted.png"),
]


def render(source: Path, output: Path) -> None:
    subprocess.run(
        ["rsvg-convert", "-w", "1024", "-h", "1024", str(source), "-o", str(output)],
        check=True,
    )
    print(f"rendered {output.relative_to(ROOT)}")


def main() -> int:
    if shutil.which("rsvg-convert") is None:
        print("error: rsvg-convert not found (brew install librsvg)", file=sys.stderr)
        return 1

    for source_name, output_name in VARIANTS:
        source = SOURCE_DIR / source_name
        if not source.exists():
            print(f"error: missing source {source}", file=sys.stderr)
            return 1
        render(source, OUTPUT_DIR / output_name)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
