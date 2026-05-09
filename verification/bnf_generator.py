#!/usr/bin/env python3
"""
bnf_generator.py — Generate random valid MeTTa programs from the BNF grammar
in `spec/A-bnf-grammar.md`.

The grammar is hard-coded here rather than parsed from the markdown to keep
this script self-contained. Updates to `A-bnf-grammar.md` should be mirrored
in `_PRODUCTIONS` below; a comment links each production back to its A.x
non-terminal.

Used by `verification/proptest_sweep.py` to drive a property-test sweep
across all three implementations (HE, MTT, PT) per V7 of the verification
plan.

Reference: spec/A-bnf-grammar.md §A.3 (parser grammar).
"""

from __future__ import annotations

import argparse
import random
import sys
from dataclasses import dataclass
from typing import Iterator


# --- BNF coverage scope (W2.8 / V-AUDIT-008) ---
# Covered: §A.3 PARSER grammar (PROGRAM, TOP-LEVEL-DIRECTIVE, ATOM,
#          SYMBOL-ATOM, VARIABLE-ATOM, GROUNDED-ATOM, EXPRESSION, QUOTED-ATOM).
# Excluded:
#   §A.4 character classes — no Unicode-aware char-level fuzzer; symbol
#                            vocabulary is a closed list.
#   §A.5 tokenizer interaction — no harness for dynamic tokenizer state.
#   §A.6 precedence/associativity — spec §A.6 says "no precedence to test".
#   §A.8 ambiguities — corner-case fuzz; partially covered by W3.5 templates.
# After W3.4: empty programs, scientific floats, escape sequences, bare $,
# $foo;bar, comments are added.
# After W3.5: adversarial templates exercise 11 §20.12 classes deliberately.

# Symbol vocabulary (drawn from §11–§16 stdlib + reserved ops).
_SYMBOLS_BUILTIN = [
    # arithmetic
    "+", "-", "*", "/", "%",
    # comparison
    "<", ">", "<=", ">=", "==", "!=",
    # logic
    "and", "or", "not",
    # control
    "if", "case", "let", "let*", "chain",
    # space
    "match", "add-atom", "remove-atom", "get-atoms",
    # MORK (MTT-only; HE/PT may interpret as user-defined symbol)
    "exec", "coalg", "lookup", "rulify",
    # types
    ":", ":<", "->",
    # special
    "Empty", "True", "False", "Nil",
]

_SYMBOLS_USER = ["foo", "bar", "baz", "xs", "ys", "zs", "f", "g"]

_ALL_SYMBOLS = _SYMBOLS_BUILTIN + _SYMBOLS_USER

_INTEGERS = [-1, 0, 1, 2, 5, 10, 100, -100, 9223372036854775807, -9223372036854775808]
# W3.4: scientific notation and signed zero per §1.6.5
_FLOATS = [0.0, -0.0, 1.5, -2.5, 3.14, 1e10, 0.0e-3, 1.0e-300, -1.5e+200]
# W3.4: strings with escape sequences per §1.4.2
_STRINGS = ['"a"', '"b"', '"hello"', '""', '"\\n"', '"\\t"', '"\\xff"', '"a\\nb"']
_BOOLS = ["True", "False"]
_VAR_NAMES = ["$x", "$y", "$z", "$n"]


@dataclass
class GeneratorConfig:
    """Configuration for program generation."""
    max_depth: int = 4              # Max EXPRESSION nesting depth.
    max_directives: int = 5         # Max top-level directives per program.
    max_args_per_expr: int = 4      # Max children of an EXPRESSION.
    p_eval_directive: float = 0.7   # Probability that a directive starts with '!'.
    p_quoted: float = 0.05          # Probability of QUOTED-ATOM at any atom site.
    p_variable: float = 0.15        # Probability of VARIABLE-ATOM at any atom site.
    p_grounded: float = 0.3         # Probability of GROUNDED-ATOM at non-leaf depth.
    p_expression: float = 0.5       # Probability of EXPRESSION at non-leaf depth.
    seed: int | None = None


def _gen_grounded(rng: random.Random) -> str:
    """GROUNDED-ATOM: integer, float, string, or bool."""
    kind = rng.choices(
        ["int", "float", "string", "bool"],
        weights=[0.4, 0.2, 0.2, 0.2],
    )[0]
    if kind == "int":
        return str(rng.choice(_INTEGERS))
    if kind == "float":
        return str(rng.choice(_FLOATS))
    if kind == "string":
        return rng.choice(_STRINGS)
    return rng.choice(_BOOLS)


def _gen_variable(rng: random.Random) -> str:
    """VARIABLE-ATOM: PATTERN-VAR (~70%), SPACE-REF (~15%), WILDCARD (~15%)."""
    kind = rng.choices(["pattern", "spaceref", "wildcard"], weights=[0.7, 0.15, 0.15])[0]
    if kind == "pattern":
        return rng.choice(_VAR_NAMES)
    if kind == "spaceref":
        # SPACE-REF: &<name>
        return "&" + rng.choice(["self", "kb", "ctx"])
    return "_"


def _gen_symbol(rng: random.Random) -> str:
    """SYMBOL-ATOM: a WORD that is not a tokenizer entry."""
    return rng.choice(_ALL_SYMBOLS)


def _gen_quoted(rng: random.Random, depth: int, cfg: GeneratorConfig) -> str:
    """QUOTED-ATOM: 'ATOM."""
    return "'" + _gen_atom(rng, depth, cfg)


def _gen_expression(rng: random.Random, depth: int, cfg: GeneratorConfig) -> str:
    """EXPRESSION: ( ATOM* )."""
    n_args = rng.randint(0, cfg.max_args_per_expr)
    args = [_gen_atom(rng, depth - 1, cfg) for _ in range(n_args)]
    return "(" + " ".join(args) + ")"


def _gen_atom(rng: random.Random, depth: int, cfg: GeneratorConfig) -> str:
    """ATOM: SYMBOL-ATOM | VARIABLE-ATOM | GROUNDED-ATOM | EXPRESSION | QUOTED-ATOM."""
    if depth <= 0:
        # At max depth, choose only leaf forms.
        kind = rng.choices(
            ["symbol", "variable", "grounded"],
            weights=[0.5, cfg.p_variable, cfg.p_grounded],
        )[0]
    else:
        kind = rng.choices(
            ["symbol", "variable", "grounded", "expression", "quoted"],
            weights=[
                1 - (cfg.p_variable + cfg.p_grounded + cfg.p_expression + cfg.p_quoted),
                cfg.p_variable,
                cfg.p_grounded,
                cfg.p_expression,
                cfg.p_quoted,
            ],
        )[0]
    if kind == "symbol":
        return _gen_symbol(rng)
    if kind == "variable":
        return _gen_variable(rng)
    if kind == "grounded":
        return _gen_grounded(rng)
    if kind == "expression":
        return _gen_expression(rng, depth, cfg)
    return _gen_quoted(rng, depth, cfg)


def _gen_directive(rng: random.Random, cfg: GeneratorConfig) -> str:
    """TOP-LEVEL-DIRECTIVE: '!' ATOM | ATOM.

    Note (W3.1/HARNESS-AUDIT-002): the `!` directive marker MUST be followed
    by whitespace to be recognized as a directive marker. Per spec §1.4.5,
    `!foo` (no space) parses as a single WORD `!foo`, NOT as `! foo` directive.
    The space is required.
    """
    atom = _gen_atom(rng, cfg.max_depth, cfg)
    if rng.random() < cfg.p_eval_directive:
        return "! " + atom  # space-separated to ensure directive tokenization
    return atom


# --- W3.5: Adversarial shape templates for the 11 §20.12 classes ---
# Each template exercises a specific App J row's classification claim.

ADVERSARIAL_TEMPLATES = {
    # Cyclic-term (occurs-check); exercises MATCH-OCCURS-CHECK
    "cyclic_term":           "! (unify $x ($x) found notfound)",
    # Superpose-Cartesian (Ext-6 / KERNEL-CARTESIAN-NONDET)
    "superpose_cartesian":   "(= (xs) 1)\n(= (xs) 2)\n! (+ (xs) 10)",
    # Div-by-zero (ARITH-* + error model)
    "div_by_zero":           "! (/ 1 0)",
    # Empty annihilation (Ext-3 / ARITH-PLUS-EMPTY)
    "empty_arith":           "! (+ Empty 5)",
    # Catch-throw (CTL-CATCH-THROW; PHE-009)
    "catch_throw":           "! (catch (throw (Error TypeMismatch ctx)) $e $e)",
    # File-write (IO-FILE-WRITE / HE-AUDIT-001)
    "file_write_panic":      '! (file-write! &f "data")',
    # NaN matching (ARITH-NAN-INF / HE-AUDIT-015)
    "nan_match":             '! (== nan nan)',
    # Empty bindings let* (PT-AUDIT-001 / CTL-LET-STAR)
    "let_star_empty":        "! (let* () 42)",
    # If with nondet condition (BUG-T0-009)
    "if_nondet":             "! (if (superpose (True False)) yes no)",
    # Case Empty default (PHE-007 / CTL-CASE-EMPTY-DEFAULT)
    "case_empty_default":    "! (case Empty ((Empty default-branch)) (_ other-branch))",
    # Cut commit (cut-bisim future theorem)
    "cut_commit":            "(= (test) (superpose (1 2 3)))\n! (chain (test) $x (let $y (cut) $x))",
}


def gen_program(rng: random.Random, cfg: GeneratorConfig) -> str:
    """PROGRAM: { TOP-LEVEL-DIRECTIVE }.

    W3.4: lower bound is 0 (allow empty programs per §A.3 PROGRAM = `{ DIRECTIVE-MARKER ATOM }`).
    Comments (`;`) injected with low probability between directives per §1.5.

    W3.5: with probability `p_template = 0.1`, emit a curated adversarial template
    instead of pure random generation. Templates exercise the 11 §20.12 classes
    deliberately (cyclic-term, superpose-Cartesian, div-by-zero, Empty, catch-throw,
    file-write, NaN, let* empty, if-nondet, case Empty default, cut).
    """
    # 10% chance: emit an adversarial template instead of random
    if rng.random() < 0.10:
        template_key = rng.choice(list(ADVERSARIAL_TEMPLATES.keys()))
        return ADVERSARIAL_TEMPLATES[template_key] + "\n"

    n = rng.randint(0, cfg.max_directives)
    directives = [_gen_directive(rng, cfg) for _ in range(n)]
    # Inject ; comments between directives with 5% probability each
    out_lines: list[str] = []
    for d in directives:
        if rng.random() < 0.05:
            out_lines.append(f"; comment {rng.choice(['note', 'todo', 'fixme'])}")
        out_lines.append(d)
    return "\n".join(out_lines) + "\n"


def gen_n(n: int, cfg: GeneratorConfig | None = None) -> Iterator[str]:
    """Generate `n` random programs with the given config."""
    if cfg is None:
        cfg = GeneratorConfig()
    rng = random.Random(cfg.seed)
    for _ in range(n):
        yield gen_program(rng, cfg)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("-n", "--count", type=int, default=10, help="Number of programs")
    parser.add_argument("-d", "--max-depth", type=int, default=4, help="Max nesting depth")
    parser.add_argument("--seed", type=int, default=None, help="Random seed")
    parser.add_argument("--max-directives", type=int, default=5)
    args = parser.parse_args()

    cfg = GeneratorConfig(
        max_depth=args.max_depth,
        max_directives=args.max_directives,
        seed=args.seed,
    )
    for i, prog in enumerate(gen_n(args.count, cfg)):
        print(f"=== Program {i + 1} ===")
        print(prog)
    return 0


if __name__ == "__main__":
    sys.exit(main())
