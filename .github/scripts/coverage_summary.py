"""Prints a markdown coverage table (per package, and the total) from tests/coverage/measure_coverage.py's Cobertura
report: the functions the tests run, of each folder's AutoHotkey and C code.

Usage: python .github/scripts/coverage_summary.py build/coverage/coverage.xml >> "$GITHUB_STEP_SUMMARY"
"""

import sys
import xml.etree.ElementTree as ET


def cell(node: ET.Element) -> str:
    """Return a report node's functions run as a table cell: the percentage and run/total."""
    methods = list(node.iter("method"))
    run, total = sum(method.get("line-rate") == "1" for method in methods), len(methods)
    return f"{100.0 * run / total:.1f}% ({run}/{total})" if total else "–"


report = ET.parse(sys.argv[1]).getroot()
print("## Code coverage (functions run)\n")
print("| Package | Functions |")
print("|---|---|")
for package in sorted(report.iter("package"), key=lambda package: package.get("name", "")):
    print(f"| `{package.get('name')}` | {cell(package)} |")
print(f"| **Total** | **{cell(report)}** |")
