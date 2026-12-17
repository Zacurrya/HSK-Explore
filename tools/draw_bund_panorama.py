"""Re-import the painted Bund art into a new directory, never the live scene."""
from pathlib import Path
from subprocess import run
import argparse

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Unpacked Bund art masters")
    parser.add_argument("destination", type=Path, help="A new directory for review")
    args = parser.parse_args()
    run(["godot", "--headless", "--script", "tools/prepare_bund_sheets.gd", "--",
         str(args.source.resolve()), str(args.destination.resolve())],
        cwd=Path(__file__).resolve().parents[1], check=True)
