#!/usr/bin/env python3
"""Build KDE Plasma 6 theme artifacts from Modus palette definitions."""

import argparse
import json
import re
from pathlib import Path

PLACEHOLDER_RE = re.compile(r"@([A-Z0-9_]+)@")
HEX_COLOR_RE = re.compile(r"^#[0-9a-fA-F]{6}$")


def hex_to_rgb(value: str) -> str:
    if not HEX_COLOR_RE.match(value):
        raise ValueError(f"Invalid hex color: {value!r}")
    red = int(value[1:3], 16)
    green = int(value[3:5], 16)
    blue = int(value[5:7], 16)
    return f"{red},{green},{blue}"


def build_tokens(palette: dict) -> dict[str, str]:
    tokens: dict[str, str] = {}
    for key, value in palette["meta"].items():
        tokens[f"META_{key.upper()}"] = str(value)
    for key, value in palette["colors"].items():
        upper = key.upper()
        tokens[f"HEX_{upper}"] = value.lower()
        tokens[f"RGB_{upper}"] = hex_to_rgb(value)
    return tokens


def render_template(template_path: Path, tokens: dict[str, str]) -> str:
    text = template_path.read_text(encoding="utf-8")

    def replace(match: re.Match[str]) -> str:
        key = match.group(1)
        if key not in tokens:
            raise KeyError(f"Unknown placeholder @{key}@ in {template_path}")
        return tokens[key]

    return PLACEHOLDER_RE.sub(replace, text)


def write_output(path: Path, content: str, validate_json: bool = False) -> None:
    if validate_json:
        json.loads(content)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8", newline="\n")


def build_variant(src_dir: Path, out_dir: Path, palette_path: Path) -> None:
    palette = json.loads(palette_path.read_text(encoding="utf-8"))
    meta = palette["meta"]
    tokens = build_tokens(palette)

    scheme_id = meta["scheme_id"]
    desktop_theme_id = meta["desktop_theme_id"]
    look_and_feel_id = meta["look_and_feel_id"]

    # Color Scheme
    colors_content = render_template(
        src_dir / "color-schemes" / "modus.colors.in",
        tokens,
    )
    write_output(
        out_dir / "color-schemes" / f"{scheme_id}.colors",
        colors_content,
    )

    # Plasma Style (Desktop Theme)
    desktop_dir = out_dir / "plasma" / "desktoptheme" / desktop_theme_id
    write_output(desktop_dir / "colors", colors_content)
    write_output(
        desktop_dir / "metadata.json",
        render_template(
            src_dir / "plasma" / "desktoptheme" / "metadata.json.in",
            tokens,
        ),
        validate_json=True,
    )
    write_output(
        desktop_dir / "plasmarc",
        render_template(
            src_dir / "plasma" / "desktoptheme" / "plasmarc.in",
            tokens,
        ),
    )

    # Global Theme (Look and Feel) + Splash Screen
    lnf_dir = out_dir / "plasma" / "look-and-feel" / look_and_feel_id
    write_output(
        lnf_dir / "metadata.json",
        render_template(
            src_dir / "plasma" / "look-and-feel" / "metadata.json.in",
            tokens,
        ),
        validate_json=True,
    )
    write_output(
        lnf_dir / "contents" / "defaults",
        render_template(
            src_dir / "plasma" / "look-and-feel" / "contents" / "defaults.in",
            tokens,
        ),
    )
    write_output(
        lnf_dir / "contents" / "splash" / "Splash.qml",
        render_template(
            src_dir
            / "plasma"
            / "look-and-feel"
            / "contents"
            / "splash"
            / "Splash.qml.in",
            tokens,
        ),
    )

    # Konsole
    write_output(
        out_dir / "konsole" / f"{scheme_id}.colorscheme",
        render_template(
            src_dir / "konsole" / "modus.colorscheme.in",
            tokens,
        ),
    )

    # KSyntaxHighlighting (Kate / KWrite / KDevelop)
    write_output(
        out_dir
        / "org.kde.syntax-highlighting"
        / "themes"
        / f"{desktop_theme_id}.theme",
        render_template(
            src_dir / "org.kde.syntax-highlighting" / "modus.theme.in",
            tokens,
        ),
        validate_json=True,
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Build KDE Plasma 6 theme files from Modus palettes."
    )
    parser.add_argument(
        "--src",
        type=Path,
        required=True,
        help="Source directory containing palettes and templates.",
    )
    parser.add_argument(
        "--out",
        type=Path,
        required=True,
        help="Output directory matching XDG share/ layout.",
    )
    args = parser.parse_args()

    palette_paths = sorted((args.src / "palettes").glob("*.json"))
    if not palette_paths:
        raise FileNotFoundError(
            f"No palette definitions found in {args.src / 'palettes'}"
        )

    for palette_path in palette_paths:
        build_variant(args.src, args.out, palette_path)


if __name__ == "__main__":
    main()
