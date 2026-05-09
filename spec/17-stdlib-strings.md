# §17 — Stdlib: Strings

## 17.1 String type [N]

The `String` type holds UTF-8 text. The runtime representation is
`MettaValueInner::String(&'static str)` (interned via `lasso` when the
`symbols` feature gate is enabled, else `Box<str>`).

## 17.2 String construction [N]

String literals in source code are tokenized into `String` grounded atoms
per §01.4.5. The unescape pass handles `\n`, `\t`, `\\`, `\"`, `\xNN`,
`\u{...}`.

## 17.3 `format-args` [N]

`(format-args fmt arg₁ arg₂ … argₙ)` — printf-style formatting. The format
string supports:

| Spec | Meaning |
|------|---------|
| `{}` | Default formatting |
| `{:?}` | Debug formatting |
| `{:>5}` | Right-align in 5-char field |
| `{:0>3}` | Zero-padded |
| `\\{`, `\\}` | Literal braces |

Errors: `(Error <call> IncorrectArgument)` for too few args.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 17.4 String comparison **(MTT-Δ Ext-5)**

See §14.2.1 for `<`, `<=`, `>`, `>=` accepting strings (Ext-5).

---

## 17.5 String concatenation, length, contains, etc.

MeTTaTron has two **bytecode-VM-only native ops** for string handling
(registered at `src/backend/bytecode/native_registry.rs`, NOT in the
§19 grounded-FFI registry; available in the bytecode and JIT tiers):

- **`concat`** (`native_registry.rs:276-292`) — n-ary; accepts a
  mix of strings, longs, bools, atoms; returns a string with each arg
  rendered via its `Display` formatter.
- **`strlen`** (`native_registry.rs:298-314`) — unary; returns
  `Long` byte length of the string argument.

The names `string-concat`, `string-length`, `string-substring`,
`string-contains` (which earlier drafts mentioned) **do not exist** in
source. MeTTaTron uses the shorter `concat` and `strlen` names. Future
MeTTaTron versions MAY add `string-substring` and `string-contains`.

Tier: T1+ only (not in tree-walker T0). HE-bisim: `mettatron-semantic-extension`
(HE has different stdlib string-op names). PeTTa-bisim: `same` (PeTTa has
similar ops via SWI's string library).

---

## 17.6 `sort-strings`

Sorts a list of strings lexicographically.

---

## 17.7 Cross-references

- §01.4.5 String literals.
- §03.5 Grounded String type.
- §14.2.1 Ext-5 string comparison.

## 17.8 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/parser/strings.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/` (string ops, when provided)
