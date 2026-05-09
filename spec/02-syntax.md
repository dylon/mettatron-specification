# §02 — Syntactic Structure

## 2.1 Programs and directives [N]

A MeTTaTron program is a sequence of top-level directives.

```ebnf
PROGRAM   = { DIRECTIVE } ;
DIRECTIVE = ATOM | '!' ATOM ;
```

**Source-truth note [N].** The hand-written parser at
`src/parser/mod.rs:138` dispatches `!` as a **prefix operator at any
nesting level**, NOT only at top-level. So `(foo !bar)` parses to
`(foo (! bar))`, with `!` as an inner prefix. Test evidence at
`src/parser/mod.rs:660-679` (`test_parse_exclaim_prefix`) confirms
`!(+ 1 2)` parses as `(! (+ 1 2))`, where `!` is the head of the SExpr.

The semantic role of `!` (eval directive vs. ordinary atom) is enforced
by the **runner / evaluator**, not by parser dispatch. The runner at
`src/main.rs:371-443` iterates over `state.source()` and processes each
top-level value; whether `!`-prefixed or not, the value is just an atom
in the source list. Eval-directive vs. add-atom semantics are determined
by inspection of the head atom at evaluation time.

Earlier drafts asserted "`!` is recognised only at top level" — that is
**not enforced at the parser layer**. Programs that use `!` inside
nested expressions will parse successfully; whether they produce the
expected eval-directive semantics depends on whether the surrounding
context invokes the runner's directive dispatch.

**HE-Δ.** HE accepts both `!` and bare expressions for evaluation in
some configurations; MeTTaTron's runner requires explicit `!` for eval
directives at top level. App I MTT-HE-008 (classification:
`text-cosmetic` — same kernel directive shape).

## 2.2 Expressions [N]

```ebnf
EXPRESSION = '(' { ATOM } ')' ;
ATOM       = SYMBOL-ATOM | VARIABLE-ATOM | GROUNDED-ATOM | EXPRESSION
           | QUOTED-ATOM ;
QUOTED-ATOM = "'" ATOM ;     (* MTT extension *)
```

Expressions are ordered tuples; `(a b c)` and `(a c b)` are distinct atoms.

## 2.3 Atom-kind disambiguation [N]

Per §A.2 / §A.5, the distinction between `SYMBOL-ATOM` and `GROUNDED-ATOM`
is determined by the active tokenizer (§1.6). The parser is therefore
parametric over a tokenizer; for a given source plus tokenizer table, the
emitted `MettaValue` is deterministic.

## 2.4 Parse tree intermediate form [N, Full profile]

MeTTaTron exposes the parse tree via `MettaExpr` (`src/ir.rs`):

```rust
pub enum MettaExpr {
    Atom(SymbolName),
    Var(VarName, SigilKind),
    Number(NumberLiteral),
    String(StringLiteral),
    List(Vec<Spanned<MettaExpr>>),
    Quote(Box<Spanned<MettaExpr>>),
}
```

Every `MettaExpr` carries a `Span { start: Position, end: Position }`.
Projection from `MettaExpr` to `MettaValue` is specified in §A.11.3.

## 2.5 Round-trip invariant [N, partially aspirational]

For any `MettaValue` `v` produced by parsing source `S` and then
re-stringified by `repr v` (§16.4), parsing `repr(v)` again yields a
`MettaValue` α-equivalent to `v`:

```
∀ S, v. parse(S) = v ⇒ parse(repr(v)) ≡α v
```

**Test status [I, MTT-spec-1.0.0-draft].** Earlier drafts cited
`tests/proptest_integration.rs::repr_roundtrip` as enforcing this
invariant. **That test does not exist** — `tests/proptest_integration.rs`
is a 5-line file that only re-exports `compile` and `eval`. The proptests
at `tests/proptest/compile/compiling.rs` only check
`compile(...).is_ok()` / `is_err()`; they do not test the round-trip
property.

A `friendly_repr` function exists (`MettaValue::friendly_repr`, referenced
in `rholang_integration.rs:648`), but no proptest currently exercises
the round-trip. Conforming MeTTaTron implementations MUST satisfy the
invariant; conformance tests for it are aspirational at v1.0.

## 2.6 Cross-references

- §01 Lexical (token-level rules).
- §03 Atoms (semantic data model).
- App A.11 (parse-tree grammar).
- App I MTT-HE-008, MTT-HE-009 (parser-level differences).
