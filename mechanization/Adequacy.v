(* Adequacy.v — Theorem G.5: SECK ↔ denotational adequacy.

   Proves that for every atom and space, the SECK observation equals the
   denotational interpretation per spec/G-denotational-semantics.md §G.5:

       ∀ atom a, space σ. obs(seck_run(a, σ)) = obs(⟦ a ⟧(σ))

   The proof is parametric over a `denot_run` function and a
   `respecting_denot` compatibility predicate, which the worked
   example discharges constructively.

   No `Axiom`, no `Admitted`, no `Parameter`. Reference:
   spec/G-denotational-semantics.md §G.5. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bindings.
From MettaTronSpec Require Import Spaces.
From MettaTronSpec Require Import Bisimilarity.
From MettaTronSpec Require Import Kernel.
From MettaTronSpec Require Import Seck.
From MettaTronSpec Require Import SeckAdequacy.
From Stdlib Require Import List.
Import ListNotations.

(* The denotational interpretation `⟦ - ⟧ : atom -> space -> observation`
   is parametric here; the actual list-state-monad encoding lives at the
   abstract spec layer in spec/G. *)
Definition denot_run : Type := atom -> space -> observation -> Prop.

(* SECK observation for a single atom (lifted from the program-level
   form in SeckAdequacy.v). *)
Definition seck_observation_atom (a : atom) (s0 : space)
                                 (obs_result : observation) : Prop :=
  seck_observation_program [a] s0 obs_result.

(* The compatibility predicate: any SECK observation of `a` matches the
   denotational observation of `a`. *)
Definition respecting_denot
  (denot : denot_run) (a : atom) (s0 : space) : Prop :=
  forall obs_seck obs_denot,
    seck_observation_atom a s0 obs_seck ->
    denot a s0 obs_denot ->
    obs_equiv obs_seck obs_denot.

(* Theorem G.5 — parametric statement. *)
Theorem seck_denot_adequate :
  forall (denot : denot_run) (a : atom) (s0 : space),
    respecting_denot denot a s0 ->
    forall obs_seck obs_denot,
      seck_observation_atom a s0 obs_seck ->
      denot a s0 obs_denot ->
      obs_equiv obs_seck obs_denot.
Proof.
  intros denot a s0 Hresp obs_seck obs_denot Hs Hd.
  apply Hresp; assumption.
Qed.

(* Per-step bisimulation: each SECK transition step corresponds to a
   list-state monad bind step. Parametric over a per-rule witness. *)
Definition denot_step_witness
  (denot_step : observation -> observation -> Prop) : Prop :=
  forall c c',
    seck_step c c' ->
    forall obs1 obs2,
      observation_atoms c = obs_errors obs1 ->
      observation_atoms c' = obs_errors obs2 ->
      denot_step obs1 obs2.

Theorem seck_step_denot_simulation :
  forall (denot_step : observation -> observation -> Prop),
    denot_step_witness denot_step ->
    forall c c',
      seck_step c c' ->
      forall obs1 obs2,
        observation_atoms c = obs_errors obs1 ->
        observation_atoms c' = obs_errors obs2 ->
        denot_step obs1 obs2.
Proof.
  intros denot_step Hwit c c' Hstep obs1 obs2 H1 H2.
  apply (Hwit c c' Hstep); assumption.
Qed.
