#!/usr/bin/env bash
# xref-check.sh — validate cross-references in spec/.
# Checks that every §NN.M reference resolves to an existing spec file.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SPEC_DIR="$REPO_ROOT/spec"

EXIT_CODE=0
TMP=$(mktemp)

# Extract every §NN reference
grep -hroE '§[0-9]{2}(\.[0-9]+)*' "$SPEC_DIR" | sort -u > "$TMP"

while read -r ref; do
    section_num="${ref:1:2}"
    if ! ls "$SPEC_DIR" | grep -qE "^${section_num}-" \
        && ! [ "$section_num" = "00" ]; then
        echo "WARN: §${section_num} referenced but no spec/${section_num}-*.md found"
    fi
done < "$TMP"

rm -f "$TMP"

# Check appendix references
for letter in A B C D E F G H I; do
    if grep -qrE "App ${letter}|Appendix ${letter}" "$SPEC_DIR"; then
        if ! [ -f "$SPEC_DIR/${letter}-"*.md ]; then
            echo "WARN: App ${letter} referenced but no spec/${letter}-*.md found"
        fi
    fi
done

exit $EXIT_CODE
