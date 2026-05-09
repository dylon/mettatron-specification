# Appendix F — Glossary

This appendix is **informative**. It defines cross-cutting terms used in
this spec.

## A

**Alpha-equivalence (`≡α`)** — Equality of atoms up to consistent renaming
of variable atoms. Defined in §04.8.

**Antecedent** — In a MORK form `(exec p A C)`, the conjunction `A` whose
match in the MORK space triggers firing of the consequent `C`. See §23.3.

**Atom** — A unit of the MeTTa data model. Four kinds: Symbol, Variable,
Expression, Grounded. Defined in §03.

## B

**Bindings** — A finite partial map from variable atoms to atoms, plus
var-var equality assertions. See §04.4.1.

**BindingsSet** — A multiset of `Bindings` values. See §04.4.2.

**Bisimilarity** — Observational equivalence between implementations or
configurations. See §20.

**Byte-trie** — A trie data structure with byte keys; used by MORK for
high-performance space storage. See §05.3, §23.

## C

**Classification class** — One of 11 categories used to tag a divergence
between implementations: `same`, `mettatron-semantic-extension`,
`mettatron-semantic-restriction`, `tier-divergent`, `mork-form-only`,
`rholang-only`, `feature-gated`, `host-dependent`,
`host-scheduler-dependent`, `text-cosmetic`, `he-compat-library-gap`.
See §20.12.

**Conjunction (MTT)** — A logical AND of children, represented as
`MettaValueInner::Conjunction(children)`. Created by MORK forms. See §03.4.2.

**Continuation (kontinuation, `K`)** — A LIFO stack of saved return contexts
in the SECK machine. See §06.3.

**CoW environment** — Copy-on-write environment for variable bindings,
used in the SECK machine for efficient scope propagation. See §06.

## D

**Demotion** — JIT runtime fallback to a lower tier when an unsupported
case is detected; transparent per R.5. See §24.

**Directive** — A top-level program element: an atom (add-atom directive)
or `! atom` (eval directive). See §02.1, §11.

## E

**EList** — Rholang's canonical list type; round-trip-compatible with
MeTTaTron's `SExpr`. See §25.4.

**Empty** — Branch annihilation sentinel value (Ext-3). See §06.6.1, §C.

**Ext-1 .. Ext-7** — Documented intentional MeTTaTron extensions over HE.
See `docs/metta-extensions/MeTTaTron_specific.md`.

## H

**Happens-before (≺)** — Partial order on events in concurrent runs.
See §22.2.

**HE / MeTTa HE** — `hyperon-experimental`, the Rust reference
implementation of MeTTa.

**Hill-climber** — MeTTaTron's adaptive scheduler that adjusts task
priorities based on observed runtime cost. See §22.8.

## I

**ISpace<C, P, A, K>** — Rholang's reified RSpace interface. MeTTaTron's
MORK environment will implement this. See §25.3.

## K

**Kontinuation** — See *Continuation*.

## L

**lib_he.metta** — A PeTTa-compatibility shim that adds HE-style helper
operators. See §20.12 row `he-compat-library-gap`.

## M

**Memo handle** — `MettaValueInner::Memo(handle)`, an opaque token
referencing a memoization cache. See §18.6.

**MeTTaTron-Mini** — A worked sub-language used for the bisimilarity
example in §20.7.

**MORK** — A library for high-performance MeTTa-like data structures and
algorithms; provides the byte-trie and pattern-matching primitives that
MeTTaTron uses. See §05.3, §23.

**MTTS / MTTL** — MeTTaTron Serial Standard / MeTTaTron Serial Lex; byte
serialization formats. See §23.2, §25.5.

## N

**NaN-boxing** — Internal value-representation technique storing values
in 8 bytes by exploiting NaN bit patterns. **Not observable.** See §3.7.1.

**Non-determinism** — A construct that produces multiple result branches.
See §06.6, §11.x (`superpose`).

## O

**Observation tuple `O`** — `⟨results, errors, side_effects, terminates?,
mork_trie_quotient, rholang_events⟩`. See §20.1.

## P

**P²-priority pool** — MeTTaTron's adaptive priority scheduler. See §22.8.

**PathMap** — A library providing the `PathMap` byte-trie used by MORK.

**PeTTa** — `f1r3fly.io/PeTTa`, a SWI-Prolog-backed alternative MeTTa
implementation.

## Q

**Quoted (Quote macro)** — `MettaValueInner::Quoted(inner)`; a value that
is intentionally not evaluated. Created by `'expr` reader macro or `(quote a)`.
See §03.4.1.

## R

**R.1, R.2, R.3, R.4, R.5** — Simulation framework obligations for
bisimulation. R.1-R.4 inherited from metta-spec §19; R.5 is
MeTTaTron-specific (tier transparency). See §20.6.

**Rocq** — The Coq theorem prover, renamed `Rocq` in recent releases.
Used for mechanization.

**RSpace** — Rholang's reified shared-memory tuple space.

## S

**SECK machine** — MeTTaTron's `⟨S, E, C, K, Σ⟩` configuration: operand
stack + environment + control work-stack + continuation + space. See §06.

**SG1** — MeTTaTron's lazy-binding-aware matching algorithm.
Observation-equivalent to substitution-style matching. See §04.5.

**Sigil** — Variable prefix character: `$` (pattern), `&` (space-ref),
`'` (quote), `_` (wildcard). See §01.4, §A.2.

**Slab allocator** — MeTTaTron's page-based memory allocator. See `tla/SlabGC*.tla`.

**Space (`Σ`)** — An atomspace; an unordered collection of atoms. See §05.

**Spanned** — Source-position-tagged value; transparent through evaluation
and matching. See §03.5, §1.7.

**Specificity filter** *(deprecated/repudiated)* — Earlier drafts described
this as a MeTTaTron most-specific-match-wins rule. **Source explicitly says
HE has NO specificity filter** (`rule_management.rs:240-244`), and MeTTaTron
matches HE: both fire all matching rules nondeterministically. App I
MTT-HE-018 reclassified to `same`. See §07.8 reclassification.

## T

**T0, T1, T2, T3** — The four execution tiers: tree-walker, bytecode VM,
JIT stage 1, JIT stage 2. See §24.

**Tier-bail** — JIT runtime demotion to a lower tier on unsupported case.
See §24.5.

**Token** — Lexical unit produced by the parser before atom emission.
See §01.4.

## U

**Undefined (type)** — MeTTaTron-specific meta-type returned by Ext-1
`(get-metatype ())`. See §03.6, App I MTT-HE-001.

## W

**Wildcard** — A variable that matches anything but does not bind: `_`,
`_foo`. See §01.4.4.

## Z

**Zipper (`ζ`)** — A cursor into a MORK byte trie supporting zero-copy
traversal. See §05.3, §23.

## Cross-references

This glossary is auto-validated by `verification/check-glossary.py`,
which checks that every term defined here is referenced at least once in
the spec.
