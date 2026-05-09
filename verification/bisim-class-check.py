#!/usr/bin/env python3
"""
bisim-class-check.py — verify that every divergence in spec/I-divergences.md
is classified per the §20.12 taxonomy (one of 11 classes).
"""

from __future__ import annotations

import sys
from pathlib import Path
import re

REPO_ROOT = Path(__file__).resolve().parent.parent
LEDGER = REPO_ROOT / "spec" / "I-divergences.md"

VALID_CLASSES = {
    "same",
    "mettatron-semantic-extension",
    "mettatron-semantic-restriction",
    "tier-divergent",
    "mork-form-only",
    "rholang-only",
    "feature-gated",
    "host-dependent",
    "host-scheduler-dependent",
    "text-cosmetic",
    "he-compat-library-gap",
}


def main():
    text = LEDGER.read_text()
    # Each entry has a row in a markdown table; class is the last column
    rows = re.findall(r"^\| (MTT-[A-Z]+-[A-Z0-9]+) \|.*\| `([\w\-]+)` \|$",
                      text, re.MULTILINE)
    fail = 0
    for row_id, cls in rows:
        if cls not in VALID_CLASSES:
            print(f"FAIL: {row_id} has invalid class `{cls}`")
            fail += 1

    if fail:
        sys.exit(1)
    print(f"OK: {len(rows)} ledger entries, all classifications valid.")
    sys.exit(0)


if __name__ == "__main__":
    main()
