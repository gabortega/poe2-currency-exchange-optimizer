"""Draw how the reader finds one item name: direct glyph reading and the shared fallback.

Follows ReadName, NameByDrawing and NameFromLetters in src/Lib/Screen/Names.ahk.

Run from the repository root:
    python docs/diagrams/name_reading.py
"""
from pathlib import Path

import graphviz

OUTPUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "diagrams"
OUTCOME = {"fillcolor": "#FFF4D6", "color": "#C79A2E"}


def main() -> None:
    """Render docs/assets/diagrams/name-reading.gv.png."""
    graph = graphviz.Digraph("name-reading", format="png")
    graph.attr(rankdir="LR", dpi="150", fontname="Helvetica", nodesep="0.35", ranksep="0.5")
    graph.attr("node", shape="box", style="rounded,filled", fillcolor="#EEF1FA", color="#3F51B5",
               fontname="Helvetica", fontsize="11")
    graph.attr("edge", color="#555555", fontname="Helvetica", fontsize="9")

    graph.node("print", "Name picture\nseen before?")
    graph.node("direct", "Letters and digits\nin the layout’s font")
    graph.node("icon", "Item picture\nagainst every icon")
    graph.node("badge", "Tier badge\nII or III narrows the group")
    graph.node("drawings", "Whole name against the\ngroup's names drawn\nas the layout shows them")
    graph.node("matcher", "Fuzzy matching\nwithin the group, or all items")
    graph.node("named", "Item named", **OUTCOME)
    graph.node("asked", "New item window\nthe answer's picture is kept", **OUTCOME)
    graph.node("unread", "Side unread\nnothing stored", **OUTCOME)

    graph.edge("print", "named", label="yes")
    graph.edge("print", "direct", label="no")
    graph.edge("direct", "named", label="keyboard, exact item")
    graph.edge("direct", "icon", label="controller or\nunresolved name")
    graph.edge("direct", "unread", label="Item Not Set", style="dashed")
    graph.edge("icon", "badge", label="a group of\nlook-alikes")
    graph.edge("badge", "named", label="one item or exact name\nor keyboard level")
    graph.edge("badge", "drawings", label="several")
    graph.edge("badge", "matcher", label="none\n(no icon for it)")
    graph.edge("drawings", "named", label="one clearly\nmost alike")
    graph.edge("drawings", "matcher", label="no clear lead, or\na name not drawn")
    graph.edge("icon", "unread", label="no icon close:\npicture covered", style="dashed")
    graph.edge("matcher", "named", label="clearly one item")
    graph.edge("matcher", "asked", label="a level, one letter\nfrom another, unclear")

    graph.render(filename="name-reading.gv", directory=OUTPUT_DIR, cleanup=True)


if __name__ == "__main__":
    main()
