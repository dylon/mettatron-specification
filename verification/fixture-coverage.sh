#!/usr/bin/env bash
# fixture-coverage.sh — gate that fails if any conformance category is empty
# OR any App I divergence row lacks at least one fixture referencing its
# `ledger_id`. Adds the §00.12 G4/G5/G7 coverage check.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFORMANCE="$REPO_ROOT/conformance"
SPEC="$REPO_ROOT/spec"

fail=0

# (1) Every category directory must have at least one fixture pair (recursive).
EMPTY_DIRS=()
for d in "$CONFORMANCE"/M*; do
  [ -d "$d" ] || continue
  cnt=$(find "$d" -name '*.metta' | wc -l)
  if [ "$cnt" -eq 0 ]; then
    EMPTY_DIRS+=("$(basename "$d")")
  fi
done

if [ "${#EMPTY_DIRS[@]}" -gt 0 ]; then
  echo "WARN: empty conformance categories: ${EMPTY_DIRS[*]}"
  # Soft-warn for now; once the corpus is filled, switch to fail=1.
fi

# (2) Every App I divergence row should appear in at least one fixture's
# ledger_id field. We extract the IDs declared in App I §I.10 reclassification
# tables (MTT-HE-NNN, MTT-PT-NNN, MTT-TI-NNN, MTT-RH-NNN) and check each
# against grep on the .expected.yaml fixtures.

DECLARED_IDS=$(grep -oE 'MTT-(HE|PT|TI|RH)-[A-Z0-9]+' "$SPEC/I-divergences.md" \
  | sort -u | grep -v 'MTT-HE-NNN')   # exclude the schema placeholder

CITED_IDS=$(grep -hroE 'MTT-(HE|PT|TI|RH)-[A-Z0-9_]+' "$CONFORMANCE" --include='*.expected.yaml' \
  | sort -u || true)

UNCITED=$(comm -23 <(echo "$DECLARED_IDS") <(echo "$CITED_IDS") || true)

if [ -n "$UNCITED" ]; then
  uncited_count=$(echo "$UNCITED" | wc -l)
  echo "INFO: $uncited_count App I rows not yet cited by any fixture (soft gate; corpus is being filled in):"
  echo "$UNCITED" | head -10 | sed 's/^/  - /'
  [ "$uncited_count" -gt 10 ] && echo "  - ... and $((uncited_count - 10)) more"
fi

# (3) Every fixture must have a sibling .expected.yaml.
ORPHANS=()
while IFS= read -r m; do
  e="${m%.metta}.expected.yaml"
  [ -f "$e" ] || ORPHANS+=("$m")
done < <(find "$CONFORMANCE" -name '*.metta')

if [ "${#ORPHANS[@]}" -gt 0 ]; then
  echo "FAIL: .metta files without .expected.yaml:"
  for o in "${ORPHANS[@]}"; do
    echo "  - $o"
  done
  fail=1
fi

# (4) Every .expected.yaml must have a sibling .metta.
MISSING_METTA=()
while IFS= read -r e; do
  m="${e%.expected.yaml}.metta"
  [ -f "$m" ] || MISSING_METTA+=("$e")
done < <(find "$CONFORMANCE" -name '*.expected.yaml')

if [ "${#MISSING_METTA[@]}" -gt 0 ]; then
  echo "FAIL: .expected.yaml files without sibling .metta:"
  for o in "${MISSING_METTA[@]}"; do
    echo "  - $o"
  done
  fail=1
fi

# (G_PHE) every PHE-NNN row in petta-specification/spec/C-he-differences.md
# is cited by ≥1 fixture's ledger_id field or program text. Soft for now.
PETTA_C_HE="${PETTA_C_HE:-/home/dylon/Workspace/f1r3fly.io/petta-specification/spec/C-he-differences.md}"
if [ -f "$PETTA_C_HE" ]; then
  DECLARED_PHE=$(grep -oE 'PHE-[0-9]+' "$PETTA_C_HE" | sort -u || true)
  CITED_PHE=$(grep -hroE 'PHE-[0-9]+' "$CONFORMANCE" --include='*.expected.yaml' --include='*.metta' \
    | sort -u || true)
  UNCITED_PHE=$(comm -23 <(echo "$DECLARED_PHE") <(echo "$CITED_PHE") || true)
  if [ -n "$UNCITED_PHE" ]; then
    pcount=$(echo "$UNCITED_PHE" | wc -l)
    echo "INFO: G_PHE — $pcount PHE rows not yet cited (soft):"
    echo "$UNCITED_PHE" | head -5 | sed 's/^/  - /'
    [ "$pcount" -gt 5 ] && echo "  - ... and $((pcount - 5)) more"
  fi
fi

# (G_TRANS) every translator form in verification/petta-translator-forms.txt
# appears in ≥1 fixture filename or program under M11-bisimilarity-pt/3xx-translator-forms/.
PT_FORMS_FILE="$REPO_ROOT/verification/petta-translator-forms.txt"
PT_FORMS_DIR="$CONFORMANCE/M11-bisimilarity-pt/3xx-translator-forms"
if [ -f "$PT_FORMS_FILE" ] && [ -d "$PT_FORMS_DIR" ]; then
  DECLARED_FORMS=$(grep -vE '^\s*#|^\s*$' "$PT_FORMS_FILE" | sort -u)
  UNCITED_FORMS=()
  while IFS= read -r form; do
    [ -z "$form" ] && continue
    # Search for the form name as a literal token in fixtures.
    if ! grep -qrF "$form" "$PT_FORMS_DIR" 2>/dev/null; then
      UNCITED_FORMS+=("$form")
    fi
  done < <(echo "$DECLARED_FORMS")
  if [ "${#UNCITED_FORMS[@]}" -gt 0 ]; then
    echo "INFO: G_TRANS — ${#UNCITED_FORMS[@]} translator forms not yet covered (soft):"
    printf '  - %s\n' "${UNCITED_FORMS[@]:0:5}"
    [ "${#UNCITED_FORMS[@]}" -gt 5 ] && echo "  - ... and $((${#UNCITED_FORMS[@]} - 5)) more"
  fi
fi

# (G_CLASS) each of the six §10.2 classes has ≥1 representative under
# M11-bisimilarity-pt/9xx-classification-canary/.
CLASS_DIR="$CONFORMANCE/M11-bisimilarity-pt/9xx-classification-canary"
if [ -d "$CLASS_DIR" ]; then
  for class in same petta-semantic-difference he-compat-library-gap feature-gated host-dependent host-scheduler-dependent; do
    cnt=$(grep -rlE "(classification|pt_mtt):\s*$class" "$CLASS_DIR" 2>/dev/null | wc -l)
    if [ "$cnt" -lt 1 ]; then
      echo "INFO: G_CLASS — class '$class' has no representative under 9xx-classification-canary/ (soft)"
    fi
  done
fi

if [ "$fail" -eq 0 ]; then
  total_fixtures=$(find "$CONFORMANCE" -name '*.metta' | wc -l)
  total_yaml=$(find "$CONFORMANCE" -name '*.expected.yaml' | wc -l)
  echo "PASS: fixture-coverage gate ($total_fixtures .metta + $total_yaml .expected.yaml)."
fi

exit $fail
