"""Draw how the item's picture narrows the item list to a group, on one saved picture.

Follows IconGroup, ImageGrid, BadgeStrokes and TierFilter in src/Lib/Screen/IconMatch.ahk and IconErrors in Pixels.c.
The pictures and every value come from docs/diagrams/reader_panels.ahk (docs/assets/reader/method-*.png and
method-values.json).

Run from the repository root:
    python docs/diagrams/icon_matching.py
"""
import json
import struct
from pathlib import Path

import graphviz

DOCS = Path(__file__).resolve().parent.parent
READER = DOCS / "assets" / "reader"
IN_GROUP, OUTSIDE = "#FFF4D6", "#FFFFFF"


def image_cell(file: str, points: float) -> str:
    """One table cell holding a panel, its longer side `points` long."""
    header = (READER / file).read_bytes()[16:24]
    pixels_wide, pixels_high = struct.unpack(">II", header)
    ratio = points / max(pixels_wide, pixels_high)
    return (f'<TD FIXEDSIZE="TRUE" WIDTH="{pixels_wide * ratio:.0f}" HEIGHT="{pixels_high * ratio:.0f}">'
            f'<IMG SCALE="TRUE" SRC="{READER / file}"/></TD>')


def closest_icons(values: dict) -> str:
    """The icons closest to the picture, best first, the group's in amber, with their errors."""
    columns = len(values["closest"])
    grids = "".join(image_cell(icon["file"], 44) for icon in values["closest"])
    names = "".join(
        f'<TD BGCOLOR="{IN_GROUP if icon["inGroup"] else OUTSIDE}"><FONT POINT-SIZE="8">'
        f'{icon["name"].replace(" of ", "<BR/>of ")}<BR/><B>{icon["error"]}</B></FONT></TD>'
        for icon in values["closest"])
    best = values["closest"][0]["error"]
    note = (f'the {columns} closest of {values["icons"]} icons, each as its grid, and its error: the group (amber) is '
            f'every icon within {values["iconGroupGap"]} of the best ({best})')
    return (f'<<TABLE BORDER="0" CELLSPACING="2"><TR>{grids}</TR><TR>{names}</TR>'
            f'<TR><TD COLSPAN="{columns}">{note}</TD></TR></TABLE>>')


def main() -> None:
    """Render docs/assets/diagrams/icon-matching.gv.png."""
    values = json.loads((READER / "method-values.json").read_text(encoding="utf-8"))
    size = values["gridSize"]
    graph = graphviz.Digraph("icon-matching", format="png")
    graph.attr(rankdir="TB", dpi="150", fontname="Helvetica", ranksep="0.35")
    graph.attr("node", shape="box", style="rounded,filled", color="#3F51B5", fillcolor="#EEF1FA",
               fontname="Helvetica", fontsize="10", margin="0.08")
    graph.attr("edge", fontname="Helvetica", fontsize="9", color="#555555")

    screen = image_cell("method-screen.png", 340)
    where = f'{values["side"]} in {values["picture"]}'
    graph.node("screen", f'<<TABLE BORDER="0"><TR>{screen}</TR>'
                         f"<TR><TD>{where}: the item picture (amber)</TD></TR></TABLE>>")
    picture, grid = image_cell("method-icon-screen.png", 90), image_cell("method-icon-grid.png", 90)
    graph.node("grid", f'<<TABLE BORDER="0"><TR>{picture}<TD>  →  </TD>{grid}</TR>'
                       f'<TR><TD COLSPAN="3">shrunk to {size}×{size} colours over the field\'s dark colour,'
                       "<BR/>as every stored icon was</TD></TR></TABLE>>")
    graph.node("closest", closest_icons(values))
    graph.node("badge", f"Tier badge: {values['badgeStrokes']} strokes\n"
                        "(II keeps the Greater items, III the Perfect ones;\nnone drops a Greater or Perfect item "
                        "whose base is in the group)")
    graph.node("group", f"A group of {len(values['group'])}:\n" + "\n".join(values["group"]),
               fillcolor="#FFF4D6", color="#C79A2E")

    graph.edge("screen", "grid", label="  cut out")
    graph.edge("grid", "closest",
               label=f"  the average colour difference with each of the {values['icons']} icons' grids;\n"
                     f"  none under {values['maxIconError']}: the picture is covered, nothing is read")
    graph.edge("closest", "badge")
    graph.edge("badge", "group", label="  one: the item is named;\n  several: the letters or drawings pick")

    graph.render(filename="icon-matching.gv", directory=DOCS / "assets" / "diagrams", cleanup=True)


if __name__ == "__main__":
    main()
