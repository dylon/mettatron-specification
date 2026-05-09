#!/usr/bin/env python3
"""
symbol-coverage.py — verify that App B (B-symbols.md) lists every reserved
symbol present in the auto-generated inventories.

CI gate: exits non-zero if drift is detected.
"""

from __future__ import annotations

import sys
from pathlib import Path
import re

REPO_ROOT = Path(__file__).resolve().parent.parent
SPEC = REPO_ROOT / "spec"
B_SYMBOLS = SPEC / "B-symbols.md"
GENERATED = SPEC / "generated"


def extract_symbols_from_appendix() -> set[str]:
    """Extract operator names mentioned in B-symbols.md."""
    text = B_SYMBOLS.read_text()
    # Symbols appear in markdown table cells like `| name |` or `\`name\``
    syms = set(re.findall(r"`([a-zA-Z][a-zA-Z0-9_!?\-]*)`", text))
    # Also the special-form aliases from text descriptions
    syms.update(re.findall(r"`([><=]+|[%/+\-*])`", text))
    return syms


def extract_symbols_from_generated() -> set[str]:
    """Extract operator names from spec/generated/*.md."""
    syms: set[str] = set()
    if not GENERATED.exists():
        return syms
    for f in GENERATED.glob("*.md"):
        text = f.read_text()
        syms.update(re.findall(r"`([a-zA-Z][a-zA-Z0-9_!?\-]*)`", text))
    return syms


def main():
    appendix = extract_symbols_from_appendix()
    generated = extract_symbols_from_generated()

    # Generated should be a subset of appendix (every registered op listed)
    missing_in_appendix = generated - appendix
    if missing_in_appendix:
        print("FAIL: registered symbols missing from App B:")
        for s in sorted(missing_in_appendix):
            print(f"  - {s}")
        sys.exit(1)

    print(f"OK: {len(appendix)} symbols in App B; {len(generated)} in generated.")
    sys.exit(0)


if __name__ == "__main__":
    main()
