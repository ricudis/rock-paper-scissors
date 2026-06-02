#!/usr/bin/env python3
"""Build launcher and Android 12 splash assets from assets/splash/rps.png.

Outputs:
  assets/icon/app_icon.png — square crop for launcher / adaptive icon
  assets/splash/android12_splash.png — 1152×1152 art for Android 12+ native splash

Requires Pillow: pip install Pillow

After updating the splash image or crop settings:

    python3 tool/generate_app_icon.py
    dart run flutter_launcher_icons
    dart run flutter_native_splash:create
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    print("Pillow is required: pip install Pillow", file=sys.stderr)
    sys.exit(1)

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SOURCE = REPO_ROOT / "assets/splash/rps.png"
DEFAULT_ICON_OUTPUT = REPO_ROOT / "assets/icon/app_icon.png"
DEFAULT_ANDROID12_OUTPUT = REPO_ROOT / "assets/splash/android12_splash.png"

# Launcher icon crop.
DEFAULT_VERTICAL_BIAS = 0.12
DEFAULT_INSET_FRACTION = 0.06

# Android 12 splash icon must fit in a 768px-diameter circle on a 1152×1152 canvas.
ANDROID12_CANVAS = 1152
ANDROID12_SAFE_DIAMETER = 768


def generate_app_icon(
    source: Path,
    output: Path,
    *,
    vertical_bias: float = DEFAULT_VERTICAL_BIAS,
    inset_fraction: float = DEFAULT_INSET_FRACTION,
) -> None:
    if not source.is_file():
        raise FileNotFoundError(f"Source image not found: {source}")

    img = Image.open(source).convert("RGBA")
    width, height = img.size
    size = min(width, height)

    top = int((height - size) * vertical_bias)
    left = (width - size) // 2
    cropped = img.crop((left, top, left + size, top + size))

    inset = int(size * inset_fraction)
    inner_size = size - 2 * inset
    inner = cropped.resize((inner_size, inner_size), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 255))
    canvas.paste(inner, (inset, inset), inner)

    output.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(output, optimize=True)
    print(f"Wrote {output} ({size}x{size}, crop top={top}, inset={inset}px)")


def generate_android12_splash(
    source: Path,
    output: Path,
    *,
    vertical_bias: float = DEFAULT_VERTICAL_BIAS,
) -> None:
    """Scale splash art to fit the Android 12 circular mask safe zone."""
    if not source.is_file():
        raise FileNotFoundError(f"Source image not found: {source}")

    img = Image.open(source).convert("RGBA")
    width, height = img.size
    safe = ANDROID12_SAFE_DIAMETER
    scale = min(safe / width, safe / height)
    new_w = int(width * scale)
    new_h = int(height * scale)
    scaled = img.resize((new_w, new_h), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (ANDROID12_CANVAS, ANDROID12_CANVAS), (0, 0, 0, 255))
    x = (ANDROID12_CANVAS - new_w) // 2
    # Bias upward so characters sit in the visible circle (not the table).
    y = int((ANDROID12_CANVAS - new_h) * vertical_bias * 0.5)
    canvas.paste(scaled, (x, y), scaled)

    output.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(output, optimize=True)
    print(
        f"Wrote {output} ({ANDROID12_CANVAS}x{ANDROID12_CANVAS}, "
        f"art {new_w}x{new_h})"
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "-s",
        "--source",
        type=Path,
        default=DEFAULT_SOURCE,
        help=f"Splash PNG (default: {DEFAULT_SOURCE.relative_to(REPO_ROOT)})",
    )
    parser.add_argument(
        "--icon-output",
        type=Path,
        default=DEFAULT_ICON_OUTPUT,
        help=f"Launcher icon PNG (default: {DEFAULT_ICON_OUTPUT.relative_to(REPO_ROOT)})",
    )
    parser.add_argument(
        "--android12-output",
        type=Path,
        default=DEFAULT_ANDROID12_OUTPUT,
        help=(
            "Android 12 splash PNG "
            f"(default: {DEFAULT_ANDROID12_OUTPUT.relative_to(REPO_ROOT)})"
        ),
    )
    parser.add_argument(
        "--vertical-bias",
        type=float,
        default=DEFAULT_VERTICAL_BIAS,
        metavar="0-1",
        help="Upward bias for crops (default: %(default)s)",
    )
    parser.add_argument(
        "--inset",
        type=float,
        default=DEFAULT_INSET_FRACTION,
        metavar="0-1",
        help="Launcher icon padding (default: %(default)s)",
    )
    parser.add_argument(
        "--icon-only",
        action="store_true",
        help="Only regenerate the launcher icon",
    )
    parser.add_argument(
        "--android12-only",
        action="store_true",
        help="Only regenerate the Android 12 splash asset",
    )
    args = parser.parse_args()

    if not 0 <= args.vertical_bias <= 1:
        parser.error("--vertical-bias must be between 0 and 1")
    if not 0 <= args.inset < 0.5:
        parser.error("--inset must be between 0 and 0.5")

    source = args.source.resolve()
    gen_icon = not args.android12_only
    gen_a12 = not args.icon_only

    try:
        if gen_icon:
            generate_app_icon(
                source,
                args.icon_output.resolve(),
                vertical_bias=args.vertical_bias,
                inset_fraction=args.inset,
            )
        if gen_a12:
            generate_android12_splash(
                source,
                args.android12_output.resolve(),
                vertical_bias=args.vertical_bias,
            )
    except FileNotFoundError as err:
        print(err, file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
