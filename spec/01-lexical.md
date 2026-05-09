# §01 — Lexical Syntax

## 1.1 Source encoding [N]

MeTTaTron source files MUST be valid UTF-8. The decoder operates on Unicode
scalar values; no other character encodings are supported.

Reference: `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/parser/mod.rs`,
`src/tree_sitter_parser.rs` (UTF-8 decoder), `src/parser/strings.rs` (string
literal handling).

## 1.2 Whitespace [N]

A whitespace character is any Unicode scalar value `c` such that Rust's
`char::is_whitespace(c)` returns `true`. Whitespace separates tokens at top
level and inside expressions; whitespace inside string literals is preserved
verbatim.

## 1.3 Comments [N]

A comment runs from the character `;` to (but not including) the next newline
(`U+000A` LF or `U+000D` CR). A `;` inside a string literal `"..."` is part
of the string content, not a comment. A `;` inside a pattern variable
`$name;more` is part of the variable name (comment recognition is suppressed
inside variable tokens).

## 1.4 Tokens

The spec describes a **conceptual** seven-token-kind taxonomy below; the
**actual implementation** is a single-pass parser that classifies bytes
into a 10-class table (`src/parser/mod.rs:25-34`: `CLS_OTHER`, `CLS_SPACE`,
`CLS_OPEN`, `CLS_CLOSE`, `CLS_QUOTE`, `CLS_SEMI`, `CLS_OPEN_SQ`,
`CLS_CLOSE_SQ`, `CLS_OPEN_BR`, `CLS_CLOSE_BR`) plus three prefix-operator
characters (`!`, `?`, `'` at `parser/mod.rs:138-140`), and produces only
**five `MettaExpr` variants** (`src/ir.rs:94-105`): `Atom(text)`,
`String`, `Integer`, `Float`, `List`. Sigils `$`, `&`, `_` are retained
as part of `Atom(text)` and dispatched semantically later (during pattern
matching / evaluation), not at the lexical layer.

Conceptual token table:

| Token | Lexeme | Section |
|-------|--------|---------|
| `OPEN-PAREN` | `(` (also `[`, `{` are accepted as parens) | 1.4.1 |
| `CLOSE-PAREN` | `)` (also `]`, `}`) | 1.4.1 |
| `PATTERN-VAR` | `$name` (sigil retained in atom text) | 1.4.2 |
| `SPACE-REF` **(MTT)** | `&name` (sigil retained in atom text) | 1.4.3 |
| `WILDCARD` **(MTT)** | `_` or `_name` (sigil retained in atom text) | 1.4.4 |
| `STRING` | `"..."` | 1.4.5 |
| `WORD` | any other non-whitespace run | 1.4.6 |

The Tree-Sitter grammar at `tree-sitter-metta/grammar.js:60-86` does
distinguish these as separate rules (`variable`, `wildcard`,
`space_reference`, `identifier`), but that decomposition collapses by
the time the IR `MettaExpr` is built.

The reader macro `'expr` (§1.4.7) expands at parse time. **Note:**
on the hot (`ValueEmitter`) path, `'expr` produces a distinct
`MettaValueInner::Quoted(_)` value via `factory.quote`
(`src/parser/emitter.rs:119-129`). On the cold (`IrEmitter`) path, it
produces a `MettaExpr::List([Atom("quote"), arg])`. Subsequent
`ValueEmitter::emit_sexpr` (`emitter.rs:90-102`) detects `(quote X)`
SExprs and rewrites them to `Quoted(X)`. So both source forms `'X` and
`(quote X)` end up as `Quoted` on the runtime path.

### 1.4.1 Parens

`(` and `)` are exclusively used as expression delimiters. They MUST appear
in matched pairs.

### 1.4.2 Pattern variables

A pattern variable starts with `$` followed by zero or more
`var-body-char` (any non-whitespace char except `(`, `)`, `#`).
Comment-recognition is suppressed inside the variable token.

A literal `#` inside a variable name is a parse error (per metta-spec
§01.4 and matching MeTTaTron behaviour); `#` is reserved for internal
ID annotation in the runtime representation.

Examples: `$x`, `$counter`, `$Some-Long-Name!42`.

### 1.4.3 Space references **(MTT extension)**

A space reference starts with `&` followed by zero or more `var-body-char`.
At parse time it is a syntactic token; at evaluation time it resolves to a
`MettaValueInner::Space(handle)` value, looked up in the runner's space
registry.

The well-known space references include `&self` (the current module's
default space) and `&mork` (the global MORK byte-trie space, when the
`mork` feature gate is enabled).

Cross-ref: §05.4 Space registry, App B.10.

### 1.4.4 Wildcards **(MTT extension)**

A wildcard starts with `_`. The bare `_` token is the **anonymous wildcard**;
`_foo` is a **named wildcard**. Both match any atom but neither binds
during pattern matching.

The named wildcard's name is preserved for diagnostic messages but does not
contribute to bindings.

### 1.4.5 String literals

Delimited by `"`. Escape sequences:

| Escape | Meaning |
|--------|---------|
| `\\` | Literal `\` |
| `\"` | Literal `"` |
| `\'` | Literal `'` |
| `\n` | Newline (`U+000A`) |
| `\r` | Carriage return (`U+000D`) |
| `\t` | Tab (`U+0009`) |
| `\xNN` | ASCII byte `0xNN` (must be `0x00`–`0x7F`) |
| `\u{...}` | Unicode scalar value with hex code points |

Reference: `src/parser/strings.rs`.

### 1.4.6 Words

Any non-whitespace run that does NOT start with `(`, `)`, `;`, `$`, `&`,
`'`, `_`, or `"`. A word may contain any character that is not whitespace,
not a paren, and not `;` (comment-start outside of variables).

The classification of a word into `SYMBOL-ATOM` versus `GROUNDED-ATOM` is
determined at parse time by the **tokenizer** (§1.6); a word matched by
no tokenizer entry becomes a `SYMBOL-ATOM`.

### 1.4.7 Quote reader macro **(MTT extension)**

The character `'` at the start of an atom triggers the **quote reader macro**:
`'expr` parses to `(quote expr)`. This is a parser-level expansion; the
output is a normal `EXPRESSION` and behaves as such for all subsequent
phases.

The quote reader macro is **classified `text-cosmetic` for HE comparison**
when its expansion form `(quote expr)` is otherwise observable (App I
MTT-HE-009).

## 1.5 Tokenizer [N]

The MeTTaTron tokenizer is a user-extensible table of `(regex, constructor)`
pairs. **The default tokenizer is created EMPTY** (`GenericTokenizer::new`
at `src/backend/modules/tokenizer.rs:178-187`: `Self { tokens: Vec::new() }`).

Literal classification (Long, Float, Bool, String) is performed by the
parser itself via `literal_classifier::classify_and_parse` at
`src/parser/mod.rs:413-438`, **before** any tokenizer lookup. The
parser's built-in dispatch handles:

- Decimal integers: `[+-]?[0-9]+` → `MettaValueInner::Long(parsed)`.
- Decimal floats: `[+-]?[0-9]+\.[0-9]+([eE][+-]?[0-9]+)?` → `MettaValueInner::Float(parsed)`.
- Boolean literals: `True` → `MettaValueInner::Bool(true)`; `False` → `MettaValueInner::Bool(false)`.
- String literals: `"..."` → `MettaValueInner::String(unescaped)`.

User code may extend the tokenizer via `bind!` directives (§11.x); the
extension is **scope-local** to the runner session and is consulted
by `find_match` / `find_prefix_match` at `tokenizer.rs:294-316` for
WORD / STRING tokens that the parser's literal dispatch does not classify.

Earlier drafts described the default tokenizer as "registering" the
literal constructors. **That is incorrect** — the tokenizer table is
empty by default; literal classification happens at the parser layer.

## 1.6 Tokenizer lookup discipline [N]

When the parser encounters a `WORD` or `STRING` token:

1. The token text is matched against the tokenizer's regexes in **reverse
   order of registration** (most-recently registered wins).
2. On first match, the constructor is invoked with the token text; the
   resulting `MettaValueInner` becomes a `GROUNDED-ATOM` per §A.2.
3. If no match: the token becomes a `SYMBOL-ATOM` (for `WORD`) or the
   default-string `GROUNDED-ATOM` (for `STRING`).

## 1.7 Source-position metadata [N, Full profile]

MeTTaTron preserves byte-offset spans on every parsed node (`MettaExpr.Span`
in `src/ir.rs`). Spans flow through to the value layer via the
`MettaValueInner::Spanned` wrapper, which is structurally **transparent**:
matching, evaluation, and observation treat `Spanned(v, _)` identically to
`v`. Spans are **not observable** per §20.2.

## 1.8 Lexical tier-equivalence [N, MTT]

The hand-written parser (`src/parser/mod.rs`) and the Tree-Sitter parser
(`src/tree_sitter_parser.rs` + `tree-sitter-metta/grammar.js`) SHOULD
yield identical resulting `MettaValue` trees for any input that is
well-formed under both. The differential test driver is at
`src/parser/mod.rs:1201-1463` (`mod differential`); the
`assert_parsers_agree` helper at `parser/mod.rs:1239` runs both parsers
and compares results.

**Known divergence:** the differential test at `parser/mod.rs:1382-1398`
documents a case (`mmverify-utils.metta`) where Tree-Sitter splits at `$`
but the hand-written parser does not. The "MUST yield identical" claim is
therefore aspirational; **conformance tests in M01-lexical SHOULD use
inputs known to be well-formed under both parsers**.

`tests/tree_sitter_corpus.rs` (8-44) only runs the external `tree-sitter
test` CLI against the grammar's own corpus; it does NOT compare the two
parsers. The actual differential test is `mod differential` in
`src/parser/mod.rs`. Earlier drafts cited the wrong file.

## 1.9 Cross-references

- §02 Syntactic structure (combines tokens into atoms/expressions).
- §03 Atoms (the data model).
- App A BNF grammar.
- App B Reserved symbols.
- App I MTT-HE-008 (`!` directive marker), MTT-HE-009 (`'` reader macro),
  MTT-HE-V1..V4 (variable sigils).

## 1.10 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/parser/mod.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/parser/strings.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/parser/emitter.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/tree_sitter_parser.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/tree-sitter-metta/grammar.js`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/ir.rs`
