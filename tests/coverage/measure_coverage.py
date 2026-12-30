"""Measure the tests' function coverage, of the AutoHotkey code and of the C code, into one Cobertura report.

A function counts as covered when a test ran it at least once. Neither language has a coverage tool that is fast
enough here (AutoHotkey's debugger slows every line down, OpenCppCoverage the screen tests fourfold), so the functions
are instrumented in a copy of the repository: src/ and tests/ are copied to build/coverage/tree/, where every function
of src/ gets a first statement that writes its name to a hit file the first time it runs (AutoHotkey: a static
initializer, or "CoverageHit(...) ||" before a fat-arrow function's expression; C: COVERAGE_HIT, from coverage.h,
force-included through MSVC's CL variable). The copy's DLLs are built with the copy's Build-DLLs.cmd. Every process
writes its own hit file: the test runners, the copies of the app the UI tests start, and the DLLs inside them. The
repository's own files and DLLs aren't touched.

Runs the copy's RunCoreTests.ahk, RunScreenReaderGamepadTests.ahk, RunScreenReaderKeyboardTests.ahk and
RunUITests.ahk (the screen and UI tests need the item list and icons; the UI tests show windows: hands off the
mouse and keyboard). Writes build/coverage/coverage.xml (Cobertura: a
package per folder and language, a method per function); .github/scripts/coverage_summary.py and coverage_badge.py read
it. Exits 1 when a test runner failed (the report is written anyway).

Run from the repository root, on Windows, with Visual Studio's C++ build tools:
    python tests/coverage/measure_coverage.py [--skip-ui]
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
SOURCE_ROOT = REPO_ROOT / "src"
OUTPUT = REPO_ROOT / "build" / "coverage"
TREE = OUTPUT / "tree"
HITS = OUTPUT / "hits"
AUTOHOTKEY = Path(os.environ.get("AHK", r"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"))
# An AutoHotkey function definition: its name, its parameters (default values may hold one level of brackets), then
# "{" ending the line or "=>"; a call whose arguments hold a fat-arrow function (SetTimer(() => ...)) doesn't match.
AHK_FUNCTION = re.compile(r"^(\s*(?:static\s+)?([A-Za-z_]\w*)\((?:[^()]|\([^()]*\))*\)\s*)(\{\s*(?:;.*)?$|=>)")
NOT_FUNCTIONS = {"if", "while", "for", "loop", "switch", "catch", "return", "until", "else", "try"}
# A C function definition: at column 0, static or EXPORT; its body opens at the first "{" from there.
C_FUNCTION = re.compile(r"^(?:static|EXPORT)\b[^;=]*?\b([A-Za-z_]\w*)\(")
# What the instrumented AutoHotkey files include: writes each function's key once per process, to a file of its own.
AHK_HIT = """CoverageHit(key) {
    static seen := Map(), file := EnvGet("POE2_CX_COVERAGE_HITS") "\\ahk-" ProcessExist() ".txt"
    if !seen.Has(key) {
        seen[key] := 1
        try FileAppend(key "`n", file, "UTF-8-RAW")
    }
    return ""
}
"""
# What the instrumented C files are built with (cl /FI): the same, once per function per DLL and process.
C_HIT = """#pragma once
#include <process.h>
#include <stdio.h>
#include <stdlib.h>
static void CoverageWrite(const char *key) {
    char *folder = NULL, path[1024];
    size_t size = 0;
    FILE *file = NULL;
    if (_dupenv_s(&folder, &size, "POE2_CX_COVERAGE_HITS") || !folder) return;
    sprintf_s(path, sizeof path, "%s\\\\c-%d.txt", folder, _getpid());
    free(folder);
    if (!fopen_s(&file, path, "a") && file) {
        fprintf(file, "%s\\n", key);
        fclose(file);
    }
}
#define COVERAGE_HIT(key) \
    do { static int coverageSeen; if (!coverageSeen) { coverageSeen = 1; CoverageWrite(key); } } while (0)
"""

Functions = dict[str, dict[int, str]]


def ahk_functions() -> Functions:
    """Return every AutoHotkey function of src/, per file (relative to src/): its definition's line and its name."""
    functions: Functions = {}
    for path in sorted(SOURCE_ROOT.rglob("*.ahk")):
        found = functions.setdefault(path.relative_to(SOURCE_ROOT).as_posix(), {})
        for number, text in enumerate(path.read_text("utf-8").splitlines(), 1):
            match = AHK_FUNCTION.match(text)
            if match and match.group(2).lower() not in NOT_FUNCTIONS:
                found[number] = match.group(2)
    return {name: found for name, found in functions.items() if found}


def c_functions() -> dict[str, dict[int, tuple[str, int]]]:
    """Return every C function of src/, per file: its definition's line, its name and the line its body opens on."""
    functions: dict[str, dict[int, tuple[str, int]]] = {}
    for path in sorted([*SOURCE_ROOT.rglob("*.c"), *SOURCE_ROOT.rglob("*.h")]):
        lines = path.read_text("utf-8").splitlines()
        found: dict[int, tuple[str, int]] = {}
        for index, text in enumerate(lines):
            match = C_FUNCTION.match(text)
            if not match:
                continue
            opening = index
            while opening < len(lines) and "{" not in lines[opening] and not lines[opening].rstrip().endswith(";"):
                opening += 1                            # the parameters may go on (ReadPart)
            if opening < len(lines) and "{" in lines[opening]:   # not a declaration
                found[index + 1] = (match.group(1), opening + 1)
        if found:
            functions[path.relative_to(SOURCE_ROOT).as_posix()] = found
    return functions


def instrument_ahk(name: str, functions: dict[int, str]) -> None:
    """Make every function of one AutoHotkey file of the copy write its key when it first runs."""
    path = TREE / "src" / name
    lines = path.read_text("utf-8").splitlines()
    for number in sorted(functions, reverse=True):     # from the end, so the lines before keep their numbers
        match = AHK_FUNCTION.match(lines[number - 1])
        assert match, f"{name}:{number}"
        key = f'CoverageHit("{name}:{number}")'
        if match.group(3) == "=>":
            lines[number - 1] = f"{match.group(1)}=> {key} ||{lines[number - 1][match.end():]}"
        else:
            lines.insert(number, f"static CoverageSeen := {key}")
    lines.append(f'#Include "{OUTPUT / "CoverageHit.ahk"}"')   # included once per process, however many files say so
    path.write_text("\n".join(lines) + "\n", "utf-8")


def instrument_c(name: str, functions: dict[int, tuple[str, int]]) -> None:
    """Make every function of one C file of the copy write its key when it first runs."""
    path = TREE / "src" / name
    lines = path.read_text("utf-8").splitlines()
    for number, (_, opening) in functions.items():
        line = lines[opening - 1]
        brace = line.index("{") + 1
        lines[opening - 1] = f'{line[:brace]} COVERAGE_HIT("{name}:{number}");{line[brace:]}'
    path.write_text("\n".join(lines) + "\n", "utf-8")


def make_tree() -> None:
    """Copy src/, tests/ and Build-DLLs.cmd to the tree, instrument the copy of src/, build its DLLs."""
    leave_out = shutil.ignore_patterns("*.dll", "*.pdb", "*.ilk", "coverage", "__pycache__", "PoE2-CX-Optimizer*.ini",
                                       "PoE2-CX-Optimizer*.txt", "PoE2-CX-Optimizer*.csv", "Archived")
    shutil.copytree(SOURCE_ROOT, TREE / "src", ignore=leave_out)
    shutil.copytree(REPO_ROOT / "tests", TREE / "tests", ignore=leave_out)
    shutil.copy2(REPO_ROOT / "Build-DLLs.cmd", TREE)
    (OUTPUT / "CoverageHit.ahk").write_text(AHK_HIT, "utf-8")
    (OUTPUT / "coverage.h").write_text(C_HIT, "utf-8")
    for name, functions in ahk_functions().items():
        instrument_ahk(name, functions)
    for name, functions in c_functions().items():
        instrument_c(name, functions)
    result = subprocess.run(["cmd.exe", "/c", str(TREE / "Build-DLLs.cmd")], cwd=TREE, capture_output=True, text=True,
                            env={**os.environ, "CL": f'/FI"{OUTPUT / "coverage.h"}"'}, check=False)
    if result.returncode:
        sys.exit(f"{result.stdout}\nBuilding the instrumented DLLs failed.")


def run_tests(runner: str) -> bool:
    """Run one of the copy's test runners; return True if every test passed."""
    print(f"== {runner}", flush=True)
    started = time.monotonic()
    result = subprocess.run([str(AUTOHOTKEY), "/ErrorStdOut", str(TREE / "tests" / runner)], cwd=TREE,
                            env={**os.environ, "POE2_CX_COVERAGE_HITS": str(HITS)}, capture_output=True, text=True,
                            encoding="utf-8-sig", errors="replace", check=False)
    lines = (result.stdout + result.stderr).splitlines()
    shown = [line for line in lines if line.strip() and not line.lstrip().startswith("ok ")]
    print("\n".join(shown), f"({time.monotonic() - started:.0f} s)", flush=True)
    return result.returncode == 0 and any(re.search(r"\d+ passed, 0 failed", line) for line in lines)


def write_report(files: dict[str, dict[int, tuple[str, bool]]], languages: dict[str, str]) -> tuple[int, int]:
    """Write build/coverage/coverage.xml, Cobertura: a package per folder and language, a method per function, and a
    line per function (its definition), hit when it ran. Return (functions run, functions)."""
    def rate(names: list[str]) -> tuple[int, int]:
        return (sum(ran for name in names for _, ran in files[name].values()),
                sum(len(files[name]) for name in names))

    def ratio(run: int, total: int) -> str:
        return f"{run / total if total else 0:.4f}"

    packages: dict[str, list[str]] = {}
    for name in files:
        packages.setdefault(f"{Path(name).parent.as_posix()} ({languages[name]})", []).append(name)
    total_run, total = rate(list(files))
    root = ET.Element("coverage", {
        "line-rate": ratio(total_run, total), "lines-covered": str(total_run), "lines-valid": str(total),
        "branch-rate": "0", "branches-covered": "0", "branches-valid": "0", "complexity": "0", "version": "1",
        "timestamp": str(int(time.time()))})
    ET.SubElement(ET.SubElement(root, "sources"), "source").text = "src"
    package_list = ET.SubElement(root, "packages")
    for package_name in sorted(packages):
        names = sorted(packages[package_name])
        package = ET.SubElement(package_list, "package", {"name": package_name, "line-rate": ratio(*rate(names)),
                                                          "branch-rate": "0", "complexity": "0"})
        classes = ET.SubElement(package, "classes")
        for name in names:
            item = ET.SubElement(classes, "class", {"name": Path(name).name, "filename": name,
                                                    "line-rate": ratio(*rate([name])), "branch-rate": "0",
                                                    "complexity": "0"})
            methods, lines = ET.SubElement(item, "methods"), ET.SubElement(item, "lines")
            for number, (function, ran) in sorted(files[name].items()):
                method = ET.SubElement(methods, "method", {"name": function, "signature": "",
                                                           "line-rate": str(int(ran)), "branch-rate": "0"})
                ET.SubElement(ET.SubElement(method, "lines"), "line", {"number": str(number), "hits": str(int(ran))})
                ET.SubElement(lines, "line", {"number": str(number), "hits": str(int(ran))})
    ET.indent(root)
    ET.ElementTree(root).write(OUTPUT / "coverage.xml", encoding="utf-8", xml_declaration=True)
    return total_run, total


def main() -> None:
    """Instrument a copy, run its test runners, write the report."""
    parser = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    parser.add_argument("--skip-ui", action="store_true", help="leave out RunUITests.ahk (its windows appear)")
    arguments = parser.parse_args()
    if sys.platform != "win32":
        sys.exit("The tests and the coverage need Windows.")
    if not AUTOHOTKEY.exists():
        sys.exit(f"{AUTOHOTKEY} not found (set AHK to another path).")
    shutil.rmtree(OUTPUT, ignore_errors=True)
    HITS.mkdir(parents=True)
    started = time.monotonic()
    make_tree()
    print(f"Instrumented copy built in {time.monotonic() - started:.0f} s", flush=True)
    passed = True
    runners = ["RunCoreTests.ahk", "RunScreenReaderGamepadTests.ahk", "RunScreenReaderKeyboardTests.ahk"]
    for runner in runners + ([] if arguments.skip_ui else ["RunUITests.ahk"]):
        passed = run_tests(runner) and passed
    hits = {line for path in HITS.glob("*.txt") for line in path.read_text("utf-8").splitlines()}
    files: dict[str, dict[int, tuple[str, bool]]] = {}
    languages: dict[str, str] = {}
    for name, functions in ahk_functions().items():
        files[name] = {line: (function, f"{name}:{line}" in hits) for line, function in functions.items()}
        languages[name] = "AutoHotkey"
    for name, c_found in c_functions().items():
        files[name] = {line: (function, f"{name}:{line}" in hits) for line, (function, _) in c_found.items()}
        languages[name] = "C"
    run, total = write_report(files, languages)
    print(f"\nCoverage: {run} of {total} functions run ({100 * run / total:.1f} %), "
          f"report in {(OUTPUT / 'coverage.xml').relative_to(REPO_ROOT).as_posix()}")
    if not passed:
        sys.exit("A test runner failed: see its output above.")


if __name__ == "__main__":
    main()
