#!/usr/bin/env python3
"""
forbidden-placeholder-lint.py — refuses TBD/TODO/XXX/FIXME in normative
paragraphs of spec/.
"""

from __future__ import annotations

import sys
from pathlib import Path
import re

REPO_ROOT = Path(__file__).resolve().parent.parent
SPEC = REPO_ROOT / "spec"

FORBIDDEN = ["TBD", "TODO", "XXX", "FIXME"]


def main():
    fail = 0
    for path in SPEC.rglob("*.md"):
        if "generated" in path.parts:
            continue
        text = path.read_text()
        for placeholder in FORBIDDEN:
            for m in re.finditer(rf"\b{placeholder}\b", text):
                # Ignore [I] informative paragraphs
                line_start = text.rfind("\n", 0, m.start()) + 1
                line_end = text.find("\n", m.end())
                line = text[line_start:line_end]
                if "[I]" in line or "(informative" in line.lower():
                    continue
                # Heuristic: also ignore if `TBD` is in a code block
                # (between fenced ```)
                # Skip in this lite version.
                print(f"FAIL: {path.name}: line containing `{placeholder}` is "
                      f"normative")
                fail += 1

    if fail:
        sys.exit(1)
    print("OK: no forbidden placeholders in normative paragraphs.")
    sys.exit(0)


if __name__ == "__main__":
    main()
