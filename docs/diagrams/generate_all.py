"""Generate all documentation diagrams.

Run from the repository root:
    python docs/diagrams/generate_all.py
"""
import subprocess
import sys
from pathlib import Path

DIAGRAMS_DIR = Path(__file__).resolve().parent
REPO_ROOT = DIAGRAMS_DIR.parent.parent

SCRIPTS = sorted(
    p for p in DIAGRAMS_DIR.glob("*.py") if p.name != Path(__file__).name
)


def main() -> None:
    failed = []
    for script in SCRIPTS:
        print(f"  generating {script.name} …", end=" ", flush=True)
        result = subprocess.run(
            [sys.executable, str(script)],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            encoding="utf-8",
            check=False,  # a failure is reported below, then the next diagram runs
        )
        if result.returncode != 0:
            print("FAILED")
            print(result.stderr, file=sys.stderr)
            failed.append(script.name)
        else:
            print("ok")

    print()
    if failed:
        print(f"{len(failed)} diagram(s) failed: {', '.join(failed)}")
        raise SystemExit(1)
    print(f"All {len(SCRIPTS)} diagrams generated successfully.")


if __name__ == "__main__":
    main()
