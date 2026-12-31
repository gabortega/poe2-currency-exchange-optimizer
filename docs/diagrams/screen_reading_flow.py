"""Draw one press of F6: from the key to a stored pair, or to a message and nothing stored.

Follows DoRead and ReadKeyboardLayout in src/Lib/Screen/Reader.ahk.

Run from the repository root:
    python docs/diagrams/screen_reading_flow.py
"""
from pathlib import Path

import graphviz

OUTPUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "diagrams"
OUTCOME = {"fillcolor": "#FFF4D6", "color": "#C79A2E"}


def main() -> None:
    """Render docs/assets/diagrams/screen-reading-flow.gv.png."""
    graph = graphviz.Digraph("screen-reading-flow", format="png")
    graph.attr(rankdir="LR", dpi="150", fontname="Helvetica", nodesep="0.35", ranksep="0.5")
    graph.attr("node", shape="box", style="rounded,filled", fillcolor="#EEF1FA", color="#3F51B5",
               fontname="Helvetica", fontsize="11")
    graph.attr("edge", color="#555555", fontname="Helvetica", fontsize="9")

    graph.node("key", "F6\n(game window active)")
    graph.node("window", "Find the window\nPath of Exile 2")
    graph.node("boxes", "Pick the boxes\ncalibrated, or built-in scaled")
    graph.node("picture", "Take one picture\nof the window")
    graph.node("layout", "Tell the layout apart\nthe I Want label")

    controller = graphviz.Digraph(name="cluster_controller")
    controller.attr(label="Controller layout", fontname="Helvetica", fontsize="11", style="rounded", color="#AAAAAA")
    controller.node("pad_numbers", "Market Ratio,\nAvailable and Competing rows")
    controller.node("pad_names", "Names under\nBuying and Selling")
    graph.subgraph(controller)

    keyboard = graphviz.Digraph(name="cluster_keyboard")
    keyboard.attr(label="Keyboard-and-mouse layout", fontname="Helvetica", fontsize="11", style="rounded",
                  color="#AAAAAA")
    keyboard.node("key_numbers", "Market Ratio, or No Stock;\nthe popup list's rows")
    keyboard.node("key_names", "Names under\nI Want and I Have")
    graph.subgraph(keyboard)

    graph.node("checks", "Checks on the reading\n(doubtful: marked ?)")
    graph.node("stored", "Pair stored\nroute table worked out again", **OUTCOME)
    graph.node("refused", "Nothing stored\nthe status line says why", **OUTCOME)

    graph.edge("key", "window")
    graph.edge("window", "boxes")
    graph.edge("boxes", "picture")
    graph.edge("picture", "layout")
    graph.edge("layout", "pad_numbers", label="no label")
    graph.edge("layout", "key_numbers", label="I Want")
    graph.edge("pad_numbers", "pad_names")
    graph.edge("key_numbers", "key_names")
    graph.edge("pad_names", "checks")
    graph.edge("key_names", "checks")
    graph.edge("checks", "stored")
    graph.edge("picture", "refused", label="black picture", style="dashed")
    graph.edge("key_numbers", "refused", label="no popup, no ratio", style="dashed")
    graph.edge("pad_names", "refused", label="Item Not Set, covered,\nunknown pair, both lists empty", style="dashed")
    graph.edge("key_names", "refused", label="Click to Select, covered,\nunknown pair", style="dashed")

    graph.render(filename="screen-reading-flow.gv", directory=OUTPUT_DIR, cleanup=True)


if __name__ == "__main__":
    main()
