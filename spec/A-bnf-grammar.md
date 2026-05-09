# Appendix A — BNF Grammar

This appendix is **normative**. It is a condensed grammar distilled from §01
(lexical) and §02 (syntactic) of this spec.

## A.1 Notation

Extended BNF is used with the following meta-syntax:

- `α | β` — alternation.
- `{ α }` — zero or more repetitions of `α`.
- `[ α ]` — optional occurrence of `α`.
- `( α )` — grouping.
- `'x'` — literal character `x`.
- `α , β` — concatenation.
- `⟨class-name⟩` — a Unicode character class, defined in §A.4.

## A.2 Lexer grammar

```ebnf
TOKEN-STREAM = { TOKEN | WHITESPACE | COMMENT } ;

TOKEN        = OPEN-PAREN | CLOSE-PAREN
             | PATTERN-VAR | SPACE-REF | QUOTE-VAR | WILDCARD
             | STRING | WORD ;

OPEN-PAREN   = '(' ;
CLOSE-PAREN  = ')' ;

COMMENT      = ';' , { ⟨any-char-except-newline⟩ } ;

WHITESPACE   = ⟨whitespace-char⟩ , { ⟨whitespace-char⟩ } ;

PATTERN-VAR  = '$' , { ⟨var-body-char⟩ } ;
SPACE-REF    = '&' , { ⟨var-body-char⟩ } ;
QUOTE-VAR    = "'" , ATOM ;
(* QUOTE-VAR is a reader macro: 'expr expands to (quote expr) at
   parse time. The trailing ATOM is a full sub-expression. See §1.x.
   This is an MTT extension — HE does not have this reader macro. *)
WILDCARD     = '_' , [ { ⟨var-body-char⟩ } ] ;
(* WILDCARD '_' alone is the anonymous wildcard variable; '_foo' is
   a named wildcard pattern variable that does not bind. *)

STRING       = '"' , { STRING-CHAR } , '"' ;
STRING-CHAR  = ⟨any-char-except-backslash-or-dquote⟩
             | ESCAPE-SEQUENCE ;
ESCAPE-SEQUENCE
             = '\\' , ( "'" | '"' | '\\' | 'n' | 'r' | 't'
                       | HEX-ESCAPE | UNICODE-ESCAPE ) ;
HEX-ESCAPE   = 'x' , HEX-DIGIT , HEX-DIGIT ;
(* The decoded hex value MUST be in [0x00, 0x7F]; values > 0x7F
   are a syntax error. Use UNICODE-ESCAPE for higher code points. *)

UNICODE-ESCAPE
             = 'u' , '{' , HEX-DIGIT , { HEX-DIGIT } , '}' ;

HEX-DIGIT    = '0'..'9' | 'a'..'f' | 'A'..'F' ;

WORD         = ⟨word-start-char⟩ , { ⟨word-body-char⟩ } ;
(* word-start-char is any ⟨non-terminator-char⟩ except '$', '&', "'",
   '_', '"'. word-body-char is any ⟨non-terminator-char⟩. *)
```

**MeTTaTron-specific note (HE-Δ): four variable sigils.** Whereas
`metta-specification` recognizes only `$`-prefixed variables, MeTTaTron
recognizes four variable forms:

| Sigil | Class | Behaviour at match |
|-------|-------|-------------------|
| `$x` | Pattern variable | Binds during matching |
| `&y` | Space reference | Resolves to a `Space` handle in the runner's space registry |
| `'expr` | Quote reader macro | Expands to `(quote expr)` at parse time |
| `_`, `_foo` | Wildcard | Matches any atom, does not bind |

PeTTa parses `$`-prefixed and capitalized identifiers as Prolog variables;
MeTTaTron's `$` is closer to HE in spirit but adds the additional sigils.
See App I rows MTT-HE-V1..V4 and MTT-PT-V1..V4.

## A.3 Parser grammar

```ebnf
PROGRAM      = { TOP-LEVEL-DIRECTIVE } ;

TOP-LEVEL-DIRECTIVE
             = '!' , ATOM            (* eval directive *)
             | ATOM                  (* add-atom directive *)
             ;

(* The '!' marker is recognized only at top level (i.e. not nested
   inside any EXPRESSION). MeTTaTron treats '!' as a REQUIRED sigil
   at the start of a directive that should be evaluated; bare ATOMs
   at top level are added to &self without evaluation.

   HE-Δ: Behaviour matches HE.
   PT-Δ: PeTTa uses '!(' to mark eval directives; same intent. *)

ATOM         = SYMBOL-ATOM | VARIABLE-ATOM | GROUNDED-ATOM | EXPRESSION
             | QUOTED-ATOM ;

SYMBOL-ATOM  = WORD ;
(* A WORD token becomes a SYMBOL-ATOM iff no tokenizer entry matches
   it; otherwise it becomes the GROUNDED-ATOM produced by the matching
   constructor. See §A.5 for the tokenizer-lookup discipline. *)

VARIABLE-ATOM
             = PATTERN-VAR | SPACE-REF | WILDCARD ;

GROUNDED-ATOM
             = TOKENIZED(WORD) | TOKENIZED(STRING) ;
(* A WORD or STRING token becomes a GROUNDED-ATOM iff a tokenizer
   entry matches; otherwise a WORD becomes a SYMBOL-ATOM (above) and a
   STRING becomes a GROUNDED-ATOM Str via the default string tokenizer. *)

EXPRESSION   = OPEN-PAREN , { ATOM } , CLOSE-PAREN ;

QUOTED-ATOM  = "'" , ATOM ;
(* MTT extension: 'a parses as (quote a). The Quoted variant of
   MettaValueInner preserves this distinction up to evaluation. *)
```

**Token / atom-kind disambiguation [I].** The productions above mix
two conceptual layers:

1. The **lexical layer** yields TOKENs.
2. The **atom-kind layer** assigns each non-variable TOKEN to one of
   `SYMBOL-ATOM` or `GROUNDED-ATOM` by consulting the current
   tokenizer (§A.5, §1.6). The assignment depends on dynamic state.

The grammar here therefore is NOT a context-free grammar in the
standard sense: the choice between `SYMBOL-ATOM` and `GROUNDED-ATOM`
for a given WORD token is a runtime lookup. For mechanization, treat
the grammar as an operational pipeline: lex → tokenizer-lookup →
emit atom.

## A.4 Character classes [N]

- `⟨whitespace-char⟩`: any Unicode scalar value `c` such that Rust's
  `char::is_whitespace(c)` returns true.
- `⟨newline-char⟩`: `U+000A` (LF) or `U+000D` (CR).
- `⟨non-terminator-char⟩`: any Unicode scalar value that is NOT a
  `⟨whitespace-char⟩` and not one of `(`, `)`, `;`.
- `⟨any-char-except-newline⟩`: any Unicode scalar value that is not a
  `⟨newline-char⟩`.
- `⟨any-char-except-backslash-or-dquote⟩`: any Unicode scalar value that
  is not `\\` (`U+005C`) and not `"` (`U+0022`).
- `⟨word-start-char⟩`: any `⟨non-terminator-char⟩` except `$`, `&`,
  `'`, `_`, `"`. **(MTT extension: excludes `&` and `'` because of
  SPACE-REF and QUOTE-VAR sigils; excludes `_` to disambiguate from
  WILDCARD.)**
- `⟨word-body-char⟩`: any `⟨non-terminator-char⟩`.
- `⟨var-body-char⟩`: any Unicode scalar value that is NOT a
  `⟨whitespace-char⟩` and NOT one of `(`, `)`, `#`. Comment recognition
  is suppressed inside a variable token.

## A.5 Tokenizer interaction [N]

The parser calls a **tokenizer** (§01.6) to interpret `WORD` and `STRING`
tokens that have been lexed. The tokenizer is a user-extensible table of
`(regex, constructor)` pairs. When the parser produces a WORD or STRING
token, it:

1. Looks up the token text against the tokenizer's `regex` patterns, in
   **reverse order of registration** (most-recently registered wins).
2. If a match is found, calls the corresponding constructor to produce
   a `GROUNDED` atom.
3. If no match is found:
   - For a `WORD`, the atom is a `SYMBOL` with the token text as its name.
   - For a `STRING`, the atom is the default-string grounded atom
     (represented by `MettaValueInner::String(&'static str)`).

The set of tokenizer regexes in scope when a program is parsed determines
which `WORD`s are `SYMBOL`s and which are `GROUNDED`. This is a
**context-dependent** aspect of the grammar and is discussed in §01.6.

## A.6 Precedence and associativity [N]

MeTTaTron has **no operator precedence and no associativity**: every
compound expression is written with explicit parentheses.

## A.7 Whitespace and comments [N]

- At top level, whitespace and comments are interchangeable separators and
  do not produce atoms.
- Inside an expression, whitespace and comments serve as atom separators
  and do not produce atoms.
- A comment runs from `;` to (but not including) the next newline.
- A comment appearing inside a string literal `"..."` is **not** a comment;
  it is part of the string's content.

## A.8 Known parsing ambiguities [N]

The `'!'` character is **only** interpreted as a directive marker when it
appears at the start of a top-level atom. At any other position it is a
normal character.

The `'\''` character is **only** interpreted as a quote reader macro when
it appears at the start of an atom (top-level or expression-internal). At
any other position it is part of a WORD.

Consequence:
- `!name` at the start of a line parses as the directive `! name`.
- `foo!bar` parses as a single WORD `foo!bar`.
- `'foo` parses as `(quote foo)`.
- `foo'bar` parses as a single WORD `foo'bar`.

## A.9 Bracket matching [N]

Unmatched `)` or unbalanced `(` is a parse error. The error location is
specified as a character range in the source text. Reporting at least
the file, byte offset, and line/column is required. MeTTaTron uses the
`tracing` crate for error emission and the `liblevenshtein` crate for
"Did you mean?" suggestions on near-miss tokens (this is a `text-cosmetic`
divergence from HE; see App I MTT-HE-S1).

## A.10 Example parses [I]

Input:
```metta
; hello
(= (fac $n) (* $n (fac (- $n 1))))
!(fac 5)
```

Produces two top-level directives:

1. **Add-atom directive.** The expression
   `(= (fac $n) (* $n (fac (- $n 1))))`.
2. **Eval directive.** The expression `(fac 5)`, marked for evaluation.

Input (MTT-specific):
```metta
'(my literal expression)
```

Produces a single top-level directive: an add-atom of
`(quote (my literal expression))`.

Input (MTT-specific):
```metta
(get-atoms &mork)
```

Produces a single expression with three children: symbol `get-atoms`,
space-reference `&mork`, parsed but unresolved at parse time.

Input (error):
```metta
$a#5
```

Produces a parse error `'#' char is reserved for internal usage`.

## A.11 Parse-tree intermediate grammar [N, Full profile]

MeTTaTron exposes a parse-tree phase analogous to metta-spec's
`SyntaxNode`. The MeTTaTron-side type is `mettatron::ir::MettaExpr`
plus span information; the pipeline is:

```
source text → Tree-Sitter tree (tree_sitter_parser.rs)
            ‖
            → MettaExpr IR (ir.rs)
            → ValueEmitter (parser/emitter.rs)
            → MettaValue (NaN-boxed, models/metta_value.rs)
```

The Tree-Sitter grammar (`tree-sitter-metta/grammar.js`) and the
hand-written parser (`src/parser/mod.rs`) MUST agree on the same
surface grammar. A conforming MeTTaTron MUST guarantee:

```
∀ source S. parse_handwritten(S) ≡ tree_sitter_to_value(parse_treesitter(S))
```

This is enforced by the `tree_sitter_corpus.rs` integration test
(`tests/tree_sitter_corpus.rs`).

### A.11.1 `MettaExpr` IR

```
MettaExpr ::= Atom(symbol)
            | Var(name, sigil_kind)
            | Number(literal_text)
            | String(literal_text)
            | List(children)
            | Quote(child)        (* from 'expr reader macro *)
```

`sigil_kind ∈ { Pattern, SpaceRef, Quote, Wildcard }` per §A.2.

### A.11.2 Span information

Every `MettaExpr` node carries a `Span { start: Position, end: Position }`
field. `Position` records `{ line, column, byte_offset }`. Spans are
preserved through value emission via the `MettaValueInner::Spanned`
wrapper.

### A.11.3 Projection to `MettaValue`

The projection from `MettaExpr` to `MettaValue` is deterministic and
implemented in `src/parser/emitter.rs`. The projection rules:

| `MettaExpr` variant | Projection |
|---------------------|------------|
| `Atom(symbol)` | Look up tokenizer; if matched, emit grounded; else emit `MettaValueInner::Atom(symbol)` |
| `Var(name, Pattern)` | Emit a fresh-IDed pattern variable |
| `Var(name, SpaceRef)` | Resolve to `MettaValueInner::Space(handle)` if registered; else emit unresolved-space sentinel |
| `Var(name, Wildcard)` | Emit a wildcard sentinel that matches anything but does not bind |
| `Number(text)` | Parse to `Long(i64)` if no decimal/exponent; else `Float(f64)` |
| `String(text)` | Emit `MettaValueInner::String(unescape(text))` |
| `List(children)` | Recurse, emit `MettaValueInner::SExpr(...)` |
| `Quote(child)` | Recurse on `child`, wrap in `MettaValueInner::Quoted(...)` |

**Source reference.** `src/parser/emitter.rs`, `src/ir.rs`,
`src/backend/models/metta_value.rs:374-410`.

### A.11.4 Well-formedness

A parse tree is **well-formed** iff:

1. Every `List` is delimited by matching `OPEN-PAREN`/`CLOSE-PAREN`.
2. Every span is a valid sub-range of the source.
3. Children spans are non-overlapping and contained in their parent span.
4. `Quote(child)` has exactly one child.

A conforming MeTTaTron MUST produce well-formed trees on valid input.
On invalid input, it MAY produce trees with error markers but MUST not
silently accept malformed source.

## A.12 Reserved characters [N]

The following characters are reserved at top of a token and SHALL NOT
appear in `⟨word-start-char⟩` outside their reserved roles:

| Character | Role |
|-----------|------|
| `(` | OPEN-PAREN |
| `)` | CLOSE-PAREN |
| `;` | COMMENT-START (when not inside `STRING` or `PATTERN-VAR`) |
| `$` | PATTERN-VAR sigil |
| `&` | SPACE-REF sigil **(MTT extension)** |
| `'` | QUOTE-VAR sigil **(MTT extension)** |
| `_` | WILDCARD sigil **(MTT extension)** |
| `"` | STRING delimiter |
| `!` | DIRECTIVE-MARKER (top-level only) |
| `#` | reserved for internal ID annotation; literal `#` in a variable or word is a parse error |

## A.13 Cross-references

- §01 — Lexical syntax (full prose specification).
- §02 — Syntactic structure.
- §10 → §20 — Bisimilarity entry / canonical (parser-level differences are
  classified `text-cosmetic` per §20.12 unless they change atom identity).
- App B — Reserved symbols catalogue.
- App I — HE/PeTTa parser-level divergence ledger entries
  (`MTT-HE-V1`–`V4`, `MTT-HE-S1`, `MTT-PT-V1`–`V4`).
