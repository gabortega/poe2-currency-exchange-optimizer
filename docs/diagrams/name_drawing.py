"""Draw how the whole-name drawings pick one name of a group, on one saved picture.

Follows NameByDrawing in src/Lib/Screen/Names.ahk and NameFit and StrayInk in Pixels.c; the drawings are
src/Content/KeyboardNames.png. The pictures and every value come from docs/diagrams/reader_panels.ahk
(docs/assets/reader/method-*.png and method-values.json).

Run from the repository root:
    python docs/diagrams/name_drawing.py
"""
import json
import struct
from pathlib import Path

import graphviz

HERE = Path(__file__).resolve().parent
PANEL_DIR = HERE.parent / "assets" / "reader"
SHRINK = 0.45


def sized_image(file: str, extra: str = "") -> str:
    """An image cell at SHRINK of the panel's pixels, the panels being drawn 3 times larger than the screen."""
    with (PANEL_DIR / file).open("rb") as png:
        png.seek(16)
        wide, high = struct.unpack(">II", png.read(8))
    return (f'<TD {extra} FIXEDSIZE="TRUE" WIDTH="{wide * SHRINK:.0f}" HEIGHT="{high * SHRINK:.0f}">'
            f'<IMG SCALE="TRUE" SRC="{PANEL_DIR / file}"/></TD>')


def scored_drawings(drawings: list[dict]) -> str:
    """Each name of the group, as its drawing beside its score, the best first."""
    rows = "".join(f'<TR>{sized_image(d["file"])}<TD ALIGN="LEFT">{d["name"]}<BR/><B>{d["score"]}</B></TD></TR>'
                   for d in drawings)
    return (f'<<TABLE BORDER="0" CELLSPACING="3">{rows}<TR><TD COLSPAN="2">each name of the group as the layout '
            "draws it, fitted near where the text starts:<BR/>its best correlation with the whole band "
            "(1: the screen exactly)</TD></TR></TABLE>>")


def main() -> None:
    """Render docs/assets/diagrams/name-drawing.gv.png."""
    values = json.loads((PANEL_DIR / "method-values.json").read_text(encoding="utf-8"))
    best, runner_up = values["drawings"][0], values["drawings"][1]
    chart = graphviz.Digraph("name-drawing", format="png")
    chart.attr(rankdir="TB", dpi="150", fontname="Helvetica", ranksep="0.35")
    chart.attr("node", fontname="Helvetica", fontsize="10", shape="box", style="rounded,filled",
               fillcolor="#EEF1FA", color="#3F51B5", margin="0.08")
    chart.attr("edge", fontsize="9", fontname="Helvetica", color="#555555")

    chart.node("group", f"From the item picture: a group of {len(values['group'])}\n"
                        "(the same art, different names)")
    chart.node("band", f'<<TABLE BORDER="0"><TR>{sized_image("method-drawing-band.png")}</TR>'
                       "<TR><TD>the band around the name box, in shades of grey</TD></TR></TABLE>>")
    chart.node("scores", scored_drawings(values["drawings"]))
    chart.node("placed", f'<<TABLE BORDER="0"><TR>{sized_image("method-drawing-placed.png")}</TR>'
                         f"<TR><TD>{best['name']} where it fits best (amber over the screen):<BR/>"
                         f"its largest patch of ink where the screen is dark: {values['strayPatch']} pixels "
                         f"(a name is refused from {values['strayLimit']})</TD></TR></TABLE>>")
    chart.node("named", f"Named: {values['named']}", fillcolor="#FFF4D6", color="#C79A2E")

    chart.edge("group", "band")
    chart.edge("band", "scores", label="  every drawing of each name")
    chart.edge("scores", "placed",
               label=f"  the best leads the next by {values['lead']}\n"
                     f"  ({best['score']} against {runner_up['score']}; it must lead by {values['margin']})")
    chart.edge("placed", "named",
               label="  a stray stroke would mean a look-alike\n  of an item the drawings don't know")

    chart.render(filename="name-drawing.gv", directory=HERE.parent / "assets" / "diagrams", cleanup=True)


if __name__ == "__main__":
    main()
