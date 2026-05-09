#!/usr/bin/env bash
# verify-all.sh — top-level orchestrator for mettatron-specification.
# Exits non-zero on any coverage gate failure.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SPEC_DIR="$(dirname "$SCRIPT_DIR")"
COVERAGE_REPORT="$SCRIPT_DIR/coverage-report.md"

cd "$SPEC_DIR"

echo "=== mettatron-specification verify-all.sh ==="
echo

EXIT_CODE=0

run_step() {
    local name="$1"
    shift
    echo "--- $name ---"
    if "$@"; then
        echo "  PASS"
    else
        echo "  FAIL: $name"
        EXIT_CODE=1
    fi
    echo
}

# Initialize coverage report
{
    echo "# Coverage Report"
    echo
    echo "Generated: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo
} > "$COVERAGE_REPORT"

# Step 1: Cross-reference check
run_step "xref-check" "$SCRIPT_DIR/xref-check.sh"

# Step 2: Auto-generated inventory diff
run_step "check-generated" "$SCRIPT_DIR/check-generated.sh"

# Step 3: Symbol-coverage diff (App B vs auto-generated)
run_step "symbol-coverage" python3 "$SCRIPT_DIR/symbol-coverage.py"

# Step 4: Per-op template field coverage
run_step "template-coverage" python3 "$SCRIPT_DIR/template-coverage.py"

# Step 5: Input-class checklist coverage
run_step "input-class-coverage" python3 "$SCRIPT_DIR/input-class-coverage.py"

# Step 6: Forbidden-placeholder lint
run_step "forbidden-placeholder-lint" python3 "$SCRIPT_DIR/forbidden-placeholder-lint.py"

# Step 7: Conformance suite
run_step "run-conformance" python3 "$SCRIPT_DIR/run-conformance.py" --profile mettatron-core

# Step 8: Tier-consistency rerun
run_step "tier-runner" python3 "$SCRIPT_DIR/tier-runner.py"

# Step 9: 3-way comparator (HE/PeTTa/MTT)
run_step "compare-3way" python3 "$SCRIPT_DIR/compare.py" --three-way --category M11-bisimilarity-he

# Step 10: Bisim-class consistency
run_step "bisim-class-check" python3 "$SCRIPT_DIR/bisim-class-check.py"

# Step 11: MORK-form coverage
run_step "mork-coverage" "$SCRIPT_DIR/mork-coverage.sh"

# Step 12: Extension-coverage (Ext-1..Ext-7 pinning)
run_step "extension-coverage" "$SCRIPT_DIR/extension-coverage.sh"

# Step 12a: Fixture-coverage (every category populated; every App I row cited)
run_step "fixture-coverage" "$SCRIPT_DIR/fixture-coverage.sh"

# Step 13: Mechanization (Rocq)
run_step "check-mechanization" "$SCRIPT_DIR/check-mechanization.sh"

# Step 14: Profile-coverage
run_step "profile-coverage" python3 "$SCRIPT_DIR/profile-coverage.py"

# Step 15: Effect-channel coverage
run_step "effect-coverage" python3 "$SCRIPT_DIR/effect-coverage.py"

echo
echo "=== Summary ==="
if [ $EXIT_CODE -eq 0 ]; then
    echo "  ALL GATES GREEN."
else
    echo "  GATE FAILURE(S). See $COVERAGE_REPORT for details."
fi

exit $EXIT_CODE
