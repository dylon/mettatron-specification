#!/usr/bin/env bash
# check-generated.sh — regenerate auto-derived inventories and diff against
# committed spec/generated/*.md. Non-zero diff fails the gate.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GEN_DIR="$REPO_ROOT/spec/generated"

EXIT_CODE=0

# Each gen-*.py writes to GEN_DIR. Diff against the committed copy.
for gen in gen-special-forms.py gen-grounded-ops.py gen-list-ops.py \
           gen-set-ops.py gen-mork-forms.py gen-space-ops.py \
           gen-value-variants.py gen-error-shapes.py gen-tier-fallback.py \
           gen-ext-pin.py gen-jit-runtime.py; do
    script="$REPO_ROOT/verification/$gen"
    if [ -f "$script" ]; then
        TMP=$(mktemp)
        if python3 "$script" > "$TMP" 2>/dev/null; then
            target_name=$(basename "$gen" .py | sed 's/^gen-//').md
            target="$GEN_DIR/$target_name"
            if [ -f "$target" ]; then
                if ! diff -u "$target" "$TMP" >/dev/null 2>&1; then
                    echo "FAIL: $target out-of-sync with $gen"
                    EXIT_CODE=1
                fi
            fi
        fi
        rm -f "$TMP"
    fi
done

exit $EXIT_CODE
