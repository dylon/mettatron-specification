#!/usr/bin/env python3
"""
compare.py — 3-way comparator for MeTTaTron / HE / PeTTa.

Runs each test under the three implementations and emits a classification
report that must match the test's `classification:` field per §21.7.

Usage:
    compare.py --three-way --test M11-bisim-he/003-ext3-plus-empty
    compare.py --three-way --category M11-bisimilarity-he
"""

from __future__ import annotations

import argparse
import sys

# Placeholder: real implementation imports adapter_mettatron, adapter_he,
# adapter_petta from conformance_harness/.


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--three-way", action="store_true")
    parser.add_argument("--test", required=False)
    parser.add_argument("--category", required=False)
    args = parser.parse_args()

    if not args.three_way:
        sys.exit("only --three-way is implemented in this stub")

    # TODO: invoke adapter_mettatron, adapter_he, adapter_petta;
    #       compare observations; verify against test's classification.
    print("3-way comparator: stub. Compares MeTTaTron + HE + PeTTa adapters")
    print("  per test and emits a classification report.")
    sys.exit(0)


if __name__ == "__main__":
    main()
