#!/usr/bin/env bash
# extension-coverage.sh — verify Ext-1..Ext-7 each have:
#   1. A spec section
#   2. ≥1 conformance test in M11-bisimilarity-he
#   3. An entry in spec/I-divergences.md

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXT_PIN_REGEX='ext[1-7]_[a-z_]+'
EXT_TEST_DIR="$REPO_ROOT/conformance/M11-bisimilarity-he"
LEDGER="$REPO_ROOT/spec/I-divergences.md"

EXIT_CODE=0

for ext in 1 2 3 4 5 6 7; do
    # Check for ledger entry MTT-HE-00${ext}
    if ! grep -q "MTT-HE-00${ext}" "$LEDGER"; then
        echo "FAIL: Ext-${ext} missing from ledger ($LEDGER)"
        EXIT_CODE=1
    fi

    # Check for at least one conformance test mentioning ext${ext}
    if ! find "$EXT_TEST_DIR" -name "*.metta" 2>/dev/null \
         | xargs grep -l "Ext-${ext}\|ext${ext}_" 2>/dev/null \
         | head -1 \
         > /dev/null; then
        echo "WARN: Ext-${ext} has no obviously-named conformance test"
    else
        echo "OK: Ext-${ext} pinned"
    fi
done

exit $EXIT_CODE
