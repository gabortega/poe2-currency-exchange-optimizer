"""Run clang-tidy, the C linter, on the DLLs' sources with the checks in .clang-tidy; any finding fails the run.

clang-tidy comes from pip (pyproject.toml, the c-lint group) and is run from this Python environment. It reads Visual
Studio's C headers (the code uses MSVC's functions, such as wcscpy_s), so it runs on Windows with Visual Studio's C++
build tools: their environment comes from vcvars64.bat, found with vswhere as Build-DLLs.cmd finds it.

Run from the repository root, after ``pip install --group c-lint``:
    python lint/clang_tidy.py
"""
import os
import shutil
import subprocess
import sys
import sysconfig
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
SOURCES = ["src/Lib/Match.c", "src/Lib/Screen/Pixels.c", "src/Lib/Screen/Names.c", "src/Lib/Screen/Numbers.c"]
PROGRAM_FILES = Path(os.environ.get("PROGRAMFILES(X86)", r"C:\Program Files (x86)"))
INSTALLER = PROGRAM_FILES / "Microsoft Visual Studio" / "Installer"
VC_TOOLS = "Microsoft.VisualStudio.Component.VC.Tools.x86.x64"


def find_clang_tidy() -> str:
    """Return the clang-tidy of this Python environment, or stop when the c-lint group isn't installed."""
    found = shutil.which("clang-tidy", path=sysconfig.get_path("scripts"))
    if not found:
        sys.exit('clang-tidy not found: run "pip install --group c-lint" in the virtual environment.')
    return found


def visual_studio_environment() -> dict[str, str]:
    """Return the environment vcvars64.bat sets up (INCLUDE among it), or stop when Visual Studio isn't there."""
    vswhere = INSTALLER / "vswhere.exe"
    if not vswhere.exists():
        sys.exit('vswhere.exe not found: install Visual Studio or its Build Tools, "Desktop development with C++".')
    install = subprocess.run(
        [str(vswhere), "-latest", "-products", "*", "-requires", VC_TOOLS, "-property", "installationPath"],
        capture_output=True, text=True, encoding="utf-8", check=True,
    ).stdout.strip()
    if not install:
        sys.exit('Visual Studio\'s C++ build tools not found: add "Desktop development with C++" in its Installer.')
    vcvars = Path(install) / "VC" / "Auxiliary" / "Build" / "vcvars64.bat"
    environment = {**os.environ, "PATH": f"{INSTALLER};{os.environ.get('PATH', '')}"}   # vcvars64.bat calls vswhere
    # One command line, passed to cmd.exe as it is: vcvars64.bat, then the environment it leaves, one name=value a line.
    listing = subprocess.run(
        f'cmd.exe /d /s /c ""{vcvars}" >nul && set"',
        capture_output=True, text=True, encoding="utf-8", errors="replace", env=environment, check=True,
    ).stdout
    return dict(line.split("=", 1) for line in listing.splitlines() if "=" in line)


def main() -> None:
    """Lint the C sources and exit with clang-tidy's exit code (0: no finding)."""
    if sys.platform != "win32":
        sys.exit("clang-tidy reads Visual Studio's headers here: run it on Windows (CI: c-lint.yml).")
    clang_tidy = find_clang_tidy()
    result = subprocess.run(
        [clang_tidy, "--quiet", *SOURCES, "--", "-std=c11"],
        cwd=REPO_ROOT, env=visual_studio_environment(), check=False,  # findings: reported, then the exit code
    )
    if result.returncode == 0:
        print("clang-tidy: no findings")
    sys.exit(result.returncode)


if __name__ == "__main__":
    main()
