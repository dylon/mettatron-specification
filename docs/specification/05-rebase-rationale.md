# Rebase rationale: from MeTTa-HE to PeTTa

This document explains the architectural rationale for re-basing MeTTaTron's
canonical semantics from MeTTa-HE to PeTTa, and why the implementation
strategy is "Hybrid via MM2-on-MORK" rather than a literal port of
PeTTa's WAM-based execution model.

## Why rebase?

MeTTa-HE and PeTTa diverge on 13 documented semantic axes (PHE-001..PHE-013
in `petta-specification/spec/C-he-differences.md`). MeTTaTron's v1.0
canonical specification was HE-aligned, with PeTTa-compat retained as
shims (`reduce`, `progn`, quote-form). The user requirement to invert the
alignment — making PeTTa canonical and HE-compat feature-gated — drives the
re-base.

The motivating considerations are:

1. **PeTTa's semantic model is more compositional.** Translation to Prolog
   goals + SLD execution offers a uniform substrate for branching, failure,
   exceptions, and dynamic-DB updates. HE's bespoke kernel-instruction
   semantics (Empty annihilation, Cartesian over rule-defined nondet,
   bidirectional type system) are useful pragmatic conveniences but
   complicate cross-implementation reasoning.

2. **Bisimilarity tractability.** A PT-canonical MTT can be proved
   observationally equivalent to PeTTa via a single positive theorem
   (`bisim_PT_kernel_holds` in `mechanization/PeTTaDivergences.v`). The
   converse — proving MTT bisim against HE for the canonical fragment —
   already required ~33 negative classification lemmas in
   `mechanization/HEDivergences.v`. The PT direction is structurally
   simpler.

3. **Stdlib alignment.** PeTTa's stdlib aligns more closely with the
   `lib_he.metta` shim that MTT already loads for HE-compat. Several
   Ext-N rows (Ext-3 Empty annihilation, Ext-6 Cartesian) become
   feature-gated rather than canonical, simplifying the canonical
   stdlib.

## Why not just port PeTTa's WAM?

The naive interpretation of "rebase MTT on PeTTa" would be: rewrite
`spec/06-kernel-semantics.md` so the normative reduction is `translate(t)
⇒ (Gs, Out)` per PeTTa `spec/04`, with SLD execution per PeTTa
`spec/15.3`. SECK is demoted to a tier-internal detail.

This is **architecturally infeasible** for two reasons:

1. **MTT's substrate is PathMap + MORK, not WAM.** PeTTa is heavily
   integrated with the Warren Abstract Machine of SWI-Prolog: choice
   points, trail, environment frames, SLD selection, dynamic predicates,
   cut-scope all derive from WAM control flow. MeTTaTron's AtomSpace is
   PathMap + MORK, with MORK exposing the **MM2 query language**. MTT's
   pattern matching, space queries, and atomspace mutations are all
   MM2/MORK-driven. PathMap+MORK is load-bearing for the JIT tiers
   (T2/T3 compile MM2 queries to specialized bytecode) and the Rholang
   RSpace bridge (RSpace events derive from PathMap/MORK transactions).

2. **MTT cannot take a hard SWI-Prolog runtime dependency.** Adopting
   WAM would require MTT to either embed SWI-Prolog (a 60+ MB runtime
   with its own JIT, GC, and module system), or implement a WAM from
   scratch (large engineering scope; abandons the JIT investment in
   `MeTTa-Compiler-JIT/src/backend/bytecode/jit/`).

A "translate-to-Prolog-goals-and-run-on-WAM" rebase would discard the
very substrate MTT depends on for its tiered execution and Rholang
bridge.

## The adopted strategy: Hybrid via MM2-on-MORK

The chosen strategy:

- **SECK stays** as MTT's small-step abstract machine.
- **The meaning of each kernel op shifts** to PeTTa's semantics:
  - Failure → drop (not Empty)
  - Exceptions → `(Error Type Ctx)` shape (PHE-009)
  - Types → Prolog-predicate-style (PHE-008)
  - Registered symbols → `Grounded` metatype (PHE-004)
  - `eval` → re-translation (PHE-005)
  - Imports → catch-and-fail (PHE-010)
- **MM2 queries on MORK replace SLD on WAM dynamic-predicates** as the
  substrate for unification, clause lookup, and dynamic-DB operations.
- **The 13 effect kinds from PT §16.1** (per PHE-012) map to MORK
  transactions, PathMap mutations, and Rholang-bridge events.
- **SWI-Prolog is referenced only as the bisimilarity ground truth** —
  the reference implementation against which `≈_PT` is verified — never
  as MTT's runtime substrate.

This places the bisim claim in the cleanest possible position: MTT and
PeTTa agree observationally; MTT realizes PeTTa's semantics on
PathMap+MORK; PeTTa realizes the same semantics on WAM. The two
implementations differ in substrate but not in observable behavior. This
is exactly what the §20.12 11-class taxonomy was designed to capture
(`host-dependent` for substrate-internal differences that are
unobservable; `same` for everything else).

## What changes in the spec

The following chapters of `spec/` are rewritten or extended:

- `spec/06-kernel-semantics.md` — SECK kontinuation enum gains
  `K-Drop`, `K-Cut-Barrier`, `K-NegAsFailure`, `K-Catch-PT`,
  `K-MM2-Query-Branch`. HE-only failure variants move behind the
  `he-compat` feature gate.
- `spec/04-matching.md` — pattern matching adopts Prolog unification
  (occurs-check policy, var-renaming) per PHE-006.
- `spec/05-spaces.md` — adds §5.9a documenting MM2 as the post-rebase
  substrate; the PeTTa-primitive → MM2-on-MORK mapping is normative.
- `spec/08-type-system.md` — bidirectional types replaced with
  Prolog-predicate types per PHE-008.
- `spec/09-modules.md` — imports catch-and-fail per PHE-010.
- `spec/12-stdlib-control.md`, `spec/13-stdlib-atoms.md`,
  `spec/14-stdlib-arithmetic.md`, `spec/15-17-stdlib-*.md` — re-shape
  per PT semantics.
- `spec/C-errors.md` — error taxonomy per PHE-009.
- `spec/19-grounded-ffi.md`, `spec/22-concurrency.md` — effect alignment
  per PHE-012.
- `spec/20-bisimilarity.md` — `≈_PT` becomes the canonical bisim
  relation; `≈_HE` is divergence-relative.
- `spec/I-divergences.md` — App I gains §I.10 with post-rebase
  reclassifications for all ~46 entries.
- `spec/J-three-way-alignment.md` — new normative appendix; concept
  matrix with three pair-class columns.

## What changes in the implementation

`MeTTa-Compiler-JIT/` requires changes at multiple surfaces. See the
implementation rebase plan (Workstream C11 of the bisimilarity workstream)
for the per-file change list. Highlights:

- SECK kontinuation enum updates (~+15, ~-25 variants).
- Failure code path: drop semantics replaces Empty/NotReducible
  injection.
- Exception shape: `(Error Type Ctx)` constructor.
- Type-checker: predicate-style replacing bidirectional.
- Stdlib re-implementations: control / atoms / arith / strings per PT.
- MM2 query integration for kernel matching and `chain`/`let` lowering.
- JIT bail catalog updates.
- Conformance harness re-aimed at `petta-compat` profile.

## Cross-references

- `spec/I-divergences.md §I.10` — post-rebase classifications.
- `spec/J-three-way-alignment.md` — three-way alignment matrix.
- `spec/05-spaces.md §5.9a` — MM2-on-MORK substrate.
- `spec/23-mork-forms.md §23.8a` — MORK forms post-rebase.
- `petta-specification/spec/C-he-differences.md` — PHE-001..013.
- `mechanization/HEDivergences.v` — HE-axis classification lemmas.
- `mechanization/PeTTaDivergences.v` — PT-axis classification + positive
  bisim theorem.
