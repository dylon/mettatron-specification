# Theoretical Foundations

## Bisimulation

Following Park 1981, Milner 1989, Sangiorgi 2011: bisimulation is the
gold-standard equivalence between concurrent / non-deterministic systems.

For language implementations, the relevant variant is **observational
bisimilarity** (`≈_obs`) — equivalence modulo external observation.

## SOS (Plotkin 1981)

The SECK abstract machine is given via small-step structural operational
semantics (SOS) per Plotkin's foundational paper. Each kernel form has
named SOS rules in §06.5.

## Abstract Abstract Machines (Van Horn & Might 2011)

MeTTaTron's SECK is an instance of the AAM design pattern. The machine is
explicitly state-finite (operand stack, environment, control, kontinuation,
store), which makes it amenable to mechanization.

## Three-axis bisimilarity (this spec, §20)

A novel contribution of `mettatron-specification`: bisimilarity is
established along three axes simultaneously:

1. `≈_HE` — vs MeTTa HE.
2. `≈_PT` — vs PeTTa.
3. `≈_tier` — intra-MeTTaTron across tiers.

The framework parameterizes the simulation relation `R` over the comparison
implementation, with R.5 added for tier transparency.

## References

- Park, "Concurrency and Automata on Infinite Sequences," 1981.
- Milner, "Communication and Concurrency," 1989.
- Plotkin, "A Structural Approach to Operational Semantics," 1981.
- Sangiorgi, "Introduction to Bisimulation and Coinduction," 2011.
- Van Horn & Might, "Abstracting Abstract Machines," CACM 2011.
- `metta-specification/spec/19-bisimilarity.md`.
- `petta-specification/spec/10-bisimilarity.md`.
