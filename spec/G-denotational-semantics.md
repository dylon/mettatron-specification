# Appendix G — Denotational Semantics

This appendix is **informative**. It provides a parallel formulation of
the §06 SECK kernel semantics in denotational style. The denotational
model is observation-equivalent (Theorem G.5.1) to the SECK SOS.

## G.1 Domain definitions

The semantic domain is a **list-state monad** over `MettaValue`:

```
⟦ · ⟧ : Atom × Σ → List(Σ × MettaValue)
```

Each result is a (state, value) pair; the list captures non-determinism.

Source basis: metta-spec App G adapted to MeTTaTron's value space.

## G.2 Per-atom denotation

```
⟦ Symbol s ⟧(σ)            = [(σ, Symbol s)]
⟦ Variable x ⟧(σ)          = [(σ, σ.env(x))] if x ∈ dom(σ.env)
                            = [(σ, Variable x)] otherwise
⟦ Grounded g ⟧(σ)          = [(σ, Grounded g)]
⟦ (h c₁ … cₙ) ⟧(σ)         = bind(⟦ h ⟧(σ), λ(σ',h'). dispatch(h', c₁, …, cₙ, σ'))
```

The `bind` operation is the list-state monad's bind.

## G.3 Per-form dispatch

For each kernel form, the denotation is:

```
dispatch(eval, [(h c₁ … cₙ)], σ)   = ⟦ θ · body ⟧ for each rule (= h_pat body) ∈ σ with θ
dispatch(chain, [expr, $v, body], σ) = bind(⟦ expr ⟧(σ), λ(σ', v). ⟦ body[v/$v] ⟧(σ'))
dispatch(unify, [a, b, ok, fail], σ) = if a≈b ⊣ θ then ⟦ ok ⟧(σ ⊕ θ) else ⟦ fail ⟧(σ)
...
```

(Full rules per metta-spec App G.)

## G.4 MeTTaTron extensions

The Ext-3, Ext-4, Ext-5, Ext-6 rules are denoted:

```
dispatch(+, [Empty, b], σ)            = [(σ, Empty)]               -- Ext-3
dispatch(+, [a, Empty], σ)            = [(σ, Empty)]               -- Ext-3
dispatch(-, [a], σ)                   = [(σ, -a)]                   -- Ext-4
dispatch(<, [String s, String t], σ)  = [(σ, Bool(s < t lex))]     -- Ext-5
dispatch(+, [(superpose As), b], σ)   = bind(As, λa. ⟦ (+ a b) ⟧(σ))  -- Ext-6
```

## G.5 Adequacy

### G.5.1 Theorem (Adequacy)

The denotational and SECK semantics agree on observations:

```
∀ atom a, space σ. obs(seck_run(a, σ)) = obs(⟦ a ⟧(σ))
```

**Proof.** By bisimulation. Each SECK transition step corresponds to a
list-state monad bind step, modulo the operand-stack vs. continuation-stack
encoding. Mechanized in `mechanization/Adequacy.v`.

## G.6 Cross-references

- §06 Kernel SECK SOS (the operational counterpart).
- §20 Bisimilarity (the observation criterion).
- App D Metamathematics (D.1 SECK adequacy, related but distinct from G.5.1).
- `mechanization/Adequacy.v` (Qed; parametric over `respecting_denot`).
