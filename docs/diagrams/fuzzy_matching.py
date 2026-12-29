"""Draw how fuzzy matching turns the letters read into an item name, or into a question.

Follows FuzzyMatch in src/Lib/Match.c (FuzzyMatcher in src/Lib/Core.ahk prepares the names).

Run from the repository root:
    python docs/diagrams/fuzzy_matching.py
"""
from pathlib import Path

import graphviz

OUTPUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "diagrams"
OUTCOME = {"fillcolor": "#FFF4D6", "color": "#C79A2E"}


def main() -> None:
    """Render docs/assets/diagrams/fuzzy-matching.gv.png."""
    graph = graphviz.Digraph("fuzzy-matching", format="png")
    graph.attr(rankdir="LR", dpi="150", fontname="Helvetica", nodesep="0.35", ranksep="0.5")
    graph.attr("node", shape="box", style="rounded,filled", fillcolor="#EEF1FA", color="#3F51B5",
               fontname="Helvetica", fontsize="11")
    graph.attr("edge", color="#555555", fontname="Helvetica", fontsize="9")

    graph.node("reading", "Letters read\ne.g. BEXR IDOL")

    passes = graphviz.Digraph(name="cluster_passes")
    passes.attr(label="Each candidate name, twice", fontname="Helvetica", fontsize="11", style="rounded",
                color="#AAAAAA")
    passes.node("given", "As given")
    passes.node("letters_only", "Letters and digits only\n(punctuation, accents dropped)")
    graph.subgraph(passes)

    graph.node("first_word", "First words alike?\nsimilarity 0.6 or more")
    graph.node("score", "Similarity of the whole name\nbest one kept")
    graph.node("threshold", "Best reaches 0.82?")
    graph.node("competitor", "Another name at most\none edit further?")
    graph.node("named", "Item named", **OUTCOME)
    graph.node("asked", "Unclear: the caller asks\n(New item window)", **OUTCOME)
    graph.node("none", "No match", **OUTCOME)

    graph.edge("reading", "given")
    graph.edge("reading", "letters_only")
    graph.edge("given", "first_word")
    graph.edge("letters_only", "first_word")
    graph.edge("first_word", "score", label="yes")
    graph.edge("score", "threshold")
    graph.edge("threshold", "none", label="no")
    graph.edge("threshold", "competitor", label="yes")
    graph.edge("competitor", "named", label="no, or an exact match")
    graph.edge("competitor", "asked", label="yes: Bear Idol 1 edit,\nBoar Idol 2")

    graph.render(filename="fuzzy-matching.gv", directory=OUTPUT_DIR, cleanup=True)


if __name__ == "__main__":
    main()
