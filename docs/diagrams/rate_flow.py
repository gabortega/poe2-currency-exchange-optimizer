"""Draw how a rate travels from its source to the route table and the route details.

Run from the repository root:
    python docs/diagrams/rate_flow.py
"""
from pathlib import Path

import graphviz

OUTPUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "diagrams"


def main() -> None:
    """Render docs/assets/diagrams/rate-flow.gv.png."""
    graph = graphviz.Digraph("rate-flow", format="png")
    graph.attr(rankdir="LR", dpi="150", fontname="Helvetica", nodesep="0.35", ranksep="0.5")
    graph.attr("node", shape="box", style="rounded,filled", fillcolor="#EEF1FA", color="#3F51B5",
               fontname="Helvetica", fontsize="11")
    graph.attr("edge", color="#555555", fontname="Helvetica", fontsize="9")

    sources = graphviz.Digraph(name="cluster_sources")
    sources.attr(label="Sources", fontname="Helvetica", fontsize="11", style="rounded", color="#AAAAAA")
    sources.node("screen", "Screen\n(F6 in the game)")
    sources.node("typed", "Typed\n(Edit Rates > Create)")
    sources.node("api", "GGG exchange API\n(Fetch Rates)")
    graph.subgraph(sources)

    graph.node("own", "Own rates\nRateBook")
    graph.node("fetched", "Fetched rates\nApiBook")
    graph.node("in_use", "Rate that counts\nInUse")
    graph.node("routes", "Every route\nFindRoutes")
    graph.node("stock", "Stock check\nSplitByStock")
    graph.node("gold", "Gold limit, if ticked\nLimitGold")
    graph.node("table", "Route table\nsorted by the column clicked", fillcolor="#FFF4D6", color="#C79A2E")
    graph.node("details", "Route details\nthe row clicked, or the top one", fillcolor="#FFF4D6", color="#C79A2E")

    graph.edge("screen", "own")
    graph.edge("typed", "own")
    graph.edge("api", "fetched")
    graph.edge("own", "in_use", label="first 10 minutes")
    graph.edge("fetched", "in_use", label="after that, if fresh")
    graph.edge("in_use", "routes")
    graph.edge("routes", "stock")
    graph.edge("stock", "gold")
    graph.edge("gold", "table")
    graph.edge("table", "details", label="fetched rates flagged")

    graph.render(filename="rate-flow.gv", directory=OUTPUT_DIR, cleanup=True)


if __name__ == "__main__":
    main()
