"""Draw how the glyph method reads an item name, on one saved picture, from the screen to the letters read.

Follows ReadLetters in src/Lib/Screen/Names.ahk and ReadColumn, MatchLine and SearchBaselines in Names.c. The pictures
and every value come from docs/diagrams/reader_panels.ahk (docs/assets/reader/method-*.png, method-values.json).

Run from the repository root:
    python docs/diagrams/glyph_reading.py
"""
import json
import struct
from pathlib import Path

import graphviz

ASSETS = Path(__file__).resolve().parent.parent / "assets"
PANELS = ASSETS / "reader"
POINTS_PER_PIXEL = 0.5  # the panels are drawn 3 to 6 times larger than the screen; shown at half their pixels


def picture(name: str, caption: str, shrink: float = POINTS_PER_PIXEL) -> str:
    """A panel with its caption under it, as a Graphviz HTML-like label."""
    width, height = struct.unpack(">II", (PANELS / name).read_bytes()[16:24])  # the PNG header's size
    cell = f'<TD FIXEDSIZE="TRUE" WIDTH="{width * shrink:.0f}" HEIGHT="{height * shrink:.0f}">'
    return (f'<<TABLE BORDER="0" CELLSPACING="4">'
            f'<TR>{cell}<IMG SCALE="TRUE" SRC="{PANELS / name}"/></TD></TR>'
            f"<TR><TD>{caption}</TD></TR></TABLE>>")


def characters_label(characters: list[dict]) -> str:
    """The characters read, each as its glyph from KeyboardGlyphs.h with the letter and its advance under it."""
    glyphs, letters = "", ""
    for character in characters:
        width, height = struct.unpack(">II", (PANELS / character["file"]).read_bytes()[16:24])
        glyphs += (f'<TD FIXEDSIZE="TRUE" WIDTH="{width * 0.4:.0f}" HEIGHT="{height * 0.4:.0f}">'
                   f'<IMG SCALE="TRUE" SRC="{PANELS / character["file"]}"/></TD>')
        letters += f'<TD><FONT POINT-SIZE="9">{character["character"]}<BR/>{character["advance"]}</FONT></TD>'
    return (f'<<TABLE BORDER="0" CELLSPACING="1"><TR>{glyphs}</TR><TR>{letters}</TR>'
            f'<TR><TD COLSPAN="{len(characters)}">each character\'s strokes at the full size, and its width</TD></TR>'
            f"</TABLE>>")


def main() -> None:
    """Render docs/assets/diagrams/glyph-reading.gv.png."""
    values = json.loads((PANELS / "method-values.json").read_text(encoding="utf-8"))
    heights = 2 * values["baselineSearch"] + 1
    graph = graphviz.Digraph("glyph-reading", format="png")
    graph.attr(rankdir="TB", dpi="150", fontname="Helvetica", nodesep="0.3", ranksep="0.35")
    graph.attr("node", shape="box", style="rounded,filled", fillcolor="#EEF1FA", color="#3F51B5",
               fontname="Helvetica", fontsize="10", margin="0.08")
    graph.attr("edge", color="#555555", fontname="Helvetica", fontsize="9")

    graph.node("screen", picture("method-screen.png",
                                 f"{values['side']} in {values['picture']}: the name box (blue)"))
    graph.node("band", picture("method-glyph-band.png",
                               f"the band around it, {values['bandWidth']}×{values['bandHeight']} pixels at 1080p, "
                               "in shades of grey"))
    graph.node("cutoffs", picture("method-glyph-cutoffs.png",
                                  "each pixel by the cut-offs it passes (75, 135, 195):<BR/>"
                                  "dark blue one, light blue two, white all three"))
    graph.node("characters", characters_label(values["characters"]))
    graph.node("reading", f"Read: {values['reading']}\nits glyphs explain more ink than they miss:\na clear reading",
               fillcolor="#FFF4D6", color="#C79A2E")

    graph.edge("screen", "band", label="  cut out, scaled to 1080p")
    graph.edge("band", "cutoffs", label="  column by column")
    graph.edge("cutoffs", "characters",
               label="  the best spelling ending at each column: ink explained,\n  less strokes that disagree "
                     f"and a cost per character;\n  tried at {heights} heights, the best score wins")
    graph.edge("characters", "reading")

    graph.render(filename="glyph-reading.gv", directory=ASSETS / "diagrams", cleanup=True)


if __name__ == "__main__":
    main()
