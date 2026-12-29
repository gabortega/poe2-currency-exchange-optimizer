"""Draws the coverage badge (an SVG in shields.io's flat style) from tests/coverage/measure_coverage.py's Cobertura
report: the share of functions the tests run, AutoHotkey and C together, colored by its level.

Usage: python .github/scripts/coverage_badge.py build/coverage/coverage.xml > coverage.svg
.github/workflows/ci.yml's coverage-badge job pushes it to the badges branch, which README.md shows.
"""

import sys
import xml.etree.ElementTree as ET

# shields.io's colors, from the highest level down
COLORS = [(90, "#4c1"), (80, "#97ca00"), (70, "#a4a61d"), (60, "#dfb317"), (50, "#fe7d37"), (0, "#e05d44")]


def percent(path: str) -> float:
    """Return the report's share of functions run, in percent."""
    root = ET.parse(path).getroot()
    covered, total = int(root.get("lines-covered", "0")), int(root.get("lines-valid", "0"))
    return 100.0 * covered / total if total else 0.0


def width(text: str) -> int:
    """Return the text's width in pixels at shields.io's 11 px Verdana, near enough for a badge."""
    return sum(4 if char in ".,:;" else 8 if char in "%m" else 7 for char in text) + 10


def badge(label: str, value: str, color: str) -> str:
    """Return the badge as SVG: the label on grey, the value on its colour, in shields.io's flat style."""
    lw, vw = width(label), width(value)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{lw + vw}" height="20" role="img" aria-label="{label}: \
{value}">
<title>{label}: {value}</title>
<linearGradient id="s" x2="0" y2="100%"><stop offset="0" stop-color="#bbb" stop-opacity=".1"/><stop offset="1" \
stop-opacity=".1"/></linearGradient>
<clipPath id="r"><rect width="{lw + vw}" height="20" rx="3" fill="#fff"/></clipPath>
<g clip-path="url(#r)"><rect width="{lw}" height="20" fill="#555"/><rect x="{lw}" width="{vw}" height="20" \
fill="{color}"/><rect width="{lw + vw}" height="20" fill="url(#s)"/></g>
<g fill="#fff" text-anchor="middle" font-family="Verdana,Geneva,DejaVu Sans,sans-serif" font-size="11">
<text x="{lw / 2}" y="15" fill="#010101" fill-opacity=".3">{label}</text><text x="{lw / 2}" y="14">{label}</text>
<text x="{lw + vw / 2}" y="15" fill="#010101" fill-opacity=".3">{value}</text><text x="{lw + vw / 2}" \
y="14">{value}</text>
</g>
</svg>
"""


if __name__ == "__main__":
    covered = percent(sys.argv[1])
    print(badge("coverage", f"{covered:.1f}%", next(color for level, color in COLORS if covered >= level)), end="")
