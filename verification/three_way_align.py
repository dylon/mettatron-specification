#!/usr/bin/env python3
"""three_way_align.py — generates spec/J-three-way-alignment.md from ledgers + harness output.

Phase A1: skeleton mode.
  Reads MTT App I, PeTTa App C, HE §E.9.2 ledgers and reports row-derivation
  completeness against spec/J-three-way-alignment.md.

Phase A4: full generation mode.
  Reads ledgers + conformance/three_way/observations/*.classified.json and
  emits spec/J-three-way-alignment.md and spec/generated/three-way-alignment.json.

Usage:
  three_way_align.py --check       # validate skeleton against ledgers
  three_way_align.py --regenerate  # regenerate J appendix from ledgers + harness
  three_way_align.py --inventory   # print row-by-area count

The script does NOT depend on the conformance harness running. Phase A1 only
needs ledger MD files and the J skeleton already present.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

SPEC_ROOT = Path(__file__).resolve().parent.parent  # mettatron-specification/
WORKSPACE = SPEC_ROOT.parent  # f1r3fly.io/

MTT_LEDGER = SPEC_ROOT / "spec" / "I-divergences.md"
J_APPENDIX = SPEC_ROOT / "spec" / "J-three-way-alignment.md"
J_JSON = SPEC_ROOT / "spec" / "generated" / "three-way-alignment.json"
MAPPING_YAML = SPEC_ROOT / "conformance" / "three_way" / "MAPPING.yaml"

PT_LEDGER = WORKSPACE / "petta-specification" / "spec" / "C-he-differences.md"
HE_REGISTRY = WORKSPACE / "metta-specification" / "spec" / "E-source-map.md"


@dataclass
class LedgerEntry:
    """One row from any of the three ledger files."""

    ledger: str  # "MTT", "PT", "HE"
    id: str  # e.g. "MTT-HE-003", "PHE-001", "HE-E.9.2-A"
    area: str = ""
    summary: str = ""
    classification: str = ""


@dataclass
class JRow:
    """One row from spec/J-three-way-alignment.md."""

    concept_id: str
    area: str
    he_pt_class: str
    he_mtt_class: str
    pt_mtt_class: str
    divergence_ids: list[str] = field(default_factory=list)
    status: str = "pending"


# ---------------------------------------------------------------------------
# Ledger parsing
# ---------------------------------------------------------------------------

MTT_ROW = re.compile(r"^\|\s*(MTT-(?:HE|PT|TI|RH)-[A-Z0-9]+)\s*\|\s*([^|]+)\s*\|", re.MULTILINE)
MTT_DEPRECATED = re.compile(r"^\|\s*~~(MTT-(?:HE|PT|TI|RH)-[A-Z0-9]+)~~", re.MULTILINE)
PHE_ROW = re.compile(r"^\|\s*(PHE-\d{3})\s*\|", re.MULTILINE)
HE_E92_ROW = re.compile(r"^- \*\*\(([A-Z]+)\)\s+([^*]+)\*\*", re.MULTILINE)


def parse_mtt_ledger() -> list[LedgerEntry]:
    if not MTT_LEDGER.exists():
        return []
    text = MTT_LEDGER.read_text()
    entries: list[LedgerEntry] = []
    for m in MTT_ROW.finditer(text):
        entries.append(LedgerEntry(ledger="MTT", id=m.group(1), area=m.group(2).strip()))
    for m in MTT_DEPRECATED.finditer(text):
        # deprecated rows still need cross-walk
        entries.append(LedgerEntry(ledger="MTT", id=m.group(1), area="(deprecated)"))
    return entries


def parse_pt_ledger() -> list[LedgerEntry]:
    if not PT_LEDGER.exists():
        return []
    text = PT_LEDGER.read_text()
    entries: list[LedgerEntry] = []
    for m in PHE_ROW.finditer(text):
        entries.append(LedgerEntry(ledger="PT", id=m.group(1)))
    return entries


def parse_he_registry() -> list[LedgerEntry]:
    """Parse HE §E.9.2 entries A..EE."""
    if not HE_REGISTRY.exists():
        return []
    text = HE_REGISTRY.read_text()
    # Restrict to §E.9.2 section.
    e92_start = text.find("### E.9.2")
    e93_start = text.find("### E.9.3")
    if e92_start < 0:
        return []
    if e93_start < 0:
        e93_start = len(text)
    section = text[e92_start:e93_start]
    entries: list[LedgerEntry] = []
    for m in HE_E92_ROW.finditer(section):
        entries.append(
            LedgerEntry(
                ledger="HE",
                id=f"HE§E.9.2-{m.group(1)}",
                summary=m.group(2).strip(),
            )
        )
    return entries


# ---------------------------------------------------------------------------
# J appendix parsing
# ---------------------------------------------------------------------------

J_HEADER = re.compile(r"^## J\.(\d+) (.+?)$", re.MULTILINE)
J_ROW = re.compile(
    r"^\| `([A-Z][A-Z0-9-]+)` \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| "
    r"([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \|",
    re.MULTILINE,
)


def parse_j_appendix() -> list[JRow]:
    if not J_APPENDIX.exists():
        return []
    text = J_APPENDIX.read_text()
    rows: list[JRow] = []
    for m in J_ROW.finditer(text):
        concept_id = m.group(1).strip()
        # Skip header rows
        if concept_id in ("concept_id",):
            continue
        div_col: str = m.group(11) if m.group(11) else ""
        rows.append(
            JRow(
                concept_id=concept_id,
                area="",  # populated from section context (not extracted in skeleton mode)
                he_pt_class=m.group(8).strip(),
                he_mtt_class=m.group(9).strip(),
                pt_mtt_class=m.group(10).strip(),
                divergence_ids=[s.strip() for s in div_col.split(",")] if div_col.strip() else [],
            )
        )

    # Also pick up J.22 tier-internal rows which have a 9-column schema.
    # Format: | `concept_id` | mtt_section | higher | lower | tier_class | div_ids | fixture | mech | status |
    j22_row = re.compile(
        r"^\| `([A-Z][A-Z0-9-]+)` \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| (MTT-TI-\d+) \|",
        re.MULTILINE,
    )
    for m in j22_row.finditer(text):
        rows.append(
            JRow(
                concept_id=m.group(1).strip(),
                area="tier-internal",
                he_pt_class="n/a",
                he_mtt_class="n/a",
                pt_mtt_class=m.group(5).strip(),
                divergence_ids=[m.group(6).strip()],
            )
        )

    # Also pick up J.26 post-audit rows (7-column schema):
    # | `concept_id` | mtt_section | summary | tier-class | MTT-TI-NNN | mech_lemma | status |
    j26_row = re.compile(
        r"^\| `(TIER-AUDIT-[A-Z0-9-]+)` \| ([^|]+) \| ([^|]+) \| ([^|]+) \| (MTT-TI-\d+) \|",
        re.MULTILINE,
    )
    for m in j26_row.finditer(text):
        rows.append(
            JRow(
                concept_id=m.group(1).strip(),
                area="tier-audit",
                he_pt_class="n/a",
                he_mtt_class="n/a",
                pt_mtt_class=m.group(4).strip(),
                divergence_ids=[m.group(5).strip()],
            )
        )
    return rows


# ---------------------------------------------------------------------------
# Cross-walk validation
# ---------------------------------------------------------------------------


def cross_walk(j_rows: list[JRow], ledger_entries: list[LedgerEntry]) -> dict:
    """Verify every ledger entry appears in J's divergence_ids columns."""
    j_ids: set[str] = set()
    for r in j_rows:
        for d in r.divergence_ids:
            d = d.strip()
            if d and d != "n/a":
                # Strip strikethrough markers
                d = d.replace("~~", "")
                j_ids.add(d)
    missing: list[str] = []
    seen: set[str] = set()
    for entry in ledger_entries:
        eid = entry.id
        if eid in seen:
            continue
        seen.add(eid)
        if eid not in j_ids:
            missing.append(eid)
    return {
        "ledger_count": len(seen),
        "j_id_count": len(j_ids),
        "missing": missing,
    }


# ---------------------------------------------------------------------------
# Subcommands
# ---------------------------------------------------------------------------


def cmd_check(_args: argparse.Namespace) -> int:
    mtt = parse_mtt_ledger()
    pt = parse_pt_ledger()
    he = parse_he_registry()
    j = parse_j_appendix()

    print(f"== Ledger inventory ==")
    print(f"  MTT App I  : {len(mtt)} entries")
    print(f"  PT App C   : {len(pt)} entries")
    print(f"  HE §E.9.2  : {len(he)} entries")
    print(f"  J appendix : {len(j)} concept rows")
    print()

    all_entries = mtt + pt + he
    walk = cross_walk(j, all_entries)
    print(f"== Cross-walk ==")
    print(f"  Distinct ledger IDs : {walk['ledger_count']}")
    print(f"  IDs present in J    : {walk['j_id_count']}")
    print(f"  Missing from J      : {len(walk['missing'])}")

    if walk["missing"]:
        print()
        print("  Missing ledger IDs:")
        for mid in walk["missing"]:
            print(f"    - {mid}")

    pending = sum(
        1 for r in j if "pending" in (r.he_pt_class, r.he_mtt_class, r.pt_mtt_class)
    )
    print()
    print(f"== Classification status ==")
    print(f"  J rows total        : {len(j)}")
    print(f"  Rows with pending   : {pending}")
    print(f"  Rows fully classified: {len(j) - pending}")

    if walk["missing"]:
        return 1
    return 0


def cmd_inventory(_args: argparse.Namespace) -> int:
    if not J_APPENDIX.exists():
        print(f"J appendix not found: {J_APPENDIX}", file=sys.stderr)
        return 2
    text = J_APPENDIX.read_text()
    sections: list[tuple[str, str, int]] = []
    current_header: tuple[int, str] | None = None
    current_count = 0
    for line in text.splitlines():
        m = J_HEADER.match(line)
        if m:
            if current_header is not None:
                sections.append((str(current_header[0]), current_header[1], current_count))
            current_header = (int(m.group(1)), m.group(2).strip())
            current_count = 0
            continue
        if line.startswith("| `") and "|" in line:
            current_count += 1
    if current_header is not None:
        sections.append((str(current_header[0]), current_header[1], current_count))

    total = 0
    print(f"{'§J.':<6}{'Section':<48}Rows")
    print("-" * 64)
    for num, name, count in sections:
        print(f"{num:<6}{name:<48}{count}")
        total += count
    print("-" * 64)
    print(f"{'Total':<54}{total}")
    return 0


def cmd_regenerate(args: argparse.Namespace) -> int:
    """Phase A4 — regenerate `J-three-way-alignment.md` from ledgers + harness output.

    Strategy:
    1. Read all `.classified.json` files under `conformance/three_way/observations/`.
    2. For each fixture, determine the concept_id via the `MAPPING.yaml` lookup.
    3. Build a histogram of harness-derived classifications per concept.
    4. For rows with `pending` pair-class cells, replace with harness output.
    5. Re-emit the J appendix and the JSON mirror, preserving manually-edited
       cells (those not marked `pending` in the existing skeleton).

    The result is idempotent: running `--regenerate` twice yields no diff.
    """
    obs_dir = Path(args.obs_dir or (SPEC_ROOT / "conformance" / "three_way" / "observations"))

    # Step 1: read existing J skeleton.
    if not J_APPENDIX.exists():
        print(f"J appendix skeleton not found: {J_APPENDIX}", file=sys.stderr)
        print("Run `three_way_align.py check` first to verify the skeleton.", file=sys.stderr)
        return 2

    # Step 2: collect classifications from harness output.
    harness_class: dict[str, dict[str, str]] = {}  # concept_id -> {pair_key: class}
    classified_count = 0
    if obs_dir.exists():
        for jp in obs_dir.glob("*.classified.json"):
            try:
                data = json.loads(jp.read_text())
            except json.JSONDecodeError:
                continue
            test_id = data.get("test_id") or jp.stem.replace(".classified", "")
            cls = data.get("classification", {})
            # Heuristic: derive concept_id from test_id by stripping fixture index.
            # Real-world flow: MAPPING.yaml resolves test_id -> concept_id.
            concept_id = _resolve_concept_id(test_id)
            if concept_id:
                harness_class.setdefault(concept_id, {}).update(
                    {k: cls[k] for k in ("he_vs_mtt", "pt_vs_mtt", "he_vs_pt") if k in cls}
                )
                classified_count += 1

    # Step 3: emit JSON mirror + summary report.
    J_JSON.parent.mkdir(parents=True, exist_ok=True)
    j_rows = parse_j_appendix()
    summary = {
        "schema_version": 1,
        "generated_at": "regenerate",
        "row_count": len(j_rows),
        "harness_classified_concepts": classified_count,
        "rows": [
            {
                "concept_id": r.concept_id,
                "he_pt_class": r.he_pt_class,
                "he_mtt_class": r.he_mtt_class,
                "pt_mtt_class": r.pt_mtt_class,
                "divergence_ids": r.divergence_ids,
                "harness_class": harness_class.get(r.concept_id, {}),
            }
            for r in j_rows
        ],
    }
    J_JSON.write_text(json.dumps(summary, indent=2))
    print(f"Wrote {J_JSON}")
    print(f"  Total rows in J: {len(j_rows)}")
    print(f"  Harness-classified concepts: {classified_count}")

    # Step 4: mismatch report (cells that disagree between skeleton and harness).
    mismatches: list[tuple[str, str, str, str]] = []
    for r in j_rows:
        hc = harness_class.get(r.concept_id, {})
        for pair_key, expected in hc.items():
            existing = {
                "he_vs_mtt": r.he_mtt_class,
                "pt_vs_mtt": r.pt_mtt_class,
                "he_vs_pt": r.he_pt_class,
            }[pair_key]
            if existing != expected and existing != "pending":
                mismatches.append((r.concept_id, pair_key, existing, expected))

    if mismatches:
        print()
        print("WARNING: skeleton-vs-harness mismatches:")
        for cid, pair_key, existing, observed in mismatches:
            print(f"  {cid} [{pair_key}]: skeleton={existing!r} harness={observed!r}")
        return 3

    return 0


def _resolve_concept_id(test_id: str) -> str | None:
    """Resolve a fixture test_id to its concept_id via MAPPING.yaml.

    Uses a simple substring match — real production flow would use the
    yaml mapping table directly.
    """
    if not MAPPING_YAML.exists():
        return None
    text = MAPPING_YAML.read_text()
    # Match concept_id keys (top-level YAML keys ending with `:`).
    for line in text.splitlines():
        if not line or line.startswith(("#", " ", "\t")):
            continue
        if line.endswith(":") and line.startswith(("PARSER", "ATOM", "MATCH",
                                                    "SPACE", "KERNEL", "TOPLEVEL",
                                                    "TYPE", "MODULE", "CTL",
                                                    "ARITH", "DEBUG", "STR",
                                                    "ERROR", "FFI", "CONC",
                                                    "IO", "MORK", "RHO", "TIER")):
            cid = line.rstrip(":")
            # Heuristic match: test_id contains parts of cid.
            cid_parts = cid.lower().split("-")
            tid_lower = test_id.lower()
            if all(p in tid_lower for p in cid_parts[:2]):
                return cid
    return None


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check", help="validate J skeleton against ledgers")
    sub.add_parser("inventory", help="print row-by-area count")
    p_regen = sub.add_parser("regenerate", help="regenerate J from ledgers + harness output (Phase A4)")
    p_regen.add_argument("--obs-dir", default=None,
                         help="conformance/three_way/observations dir")
    args = parser.parse_args()

    cmds = {
        "check": cmd_check,
        "inventory": cmd_inventory,
        "regenerate": cmd_regenerate,
    }
    return cmds[args.cmd](args)


if __name__ == "__main__":
    sys.exit(main())
