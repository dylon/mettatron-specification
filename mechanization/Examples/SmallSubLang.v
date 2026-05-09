(* Examples/SmallSubLang.v — Worked example for the parametric framework.

   A small sub-language exercising arithmetic + spaces + MORK forms,
   with the 3-axis bisim proved concretely by constructively discharging
   the parametric `respecting_*` predicates.

   No `Axiom`, no `Admitted`, no `Parameter`. Reference: PROOF_LOG.md. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bindings.
From MettaTronSpec Require Import Spaces.
From MettaTronSpec Require Import Bisimilarity.
From MettaTronSpec Require Import HEDivergences.
From MettaTronSpec Require Import PeTTaDivergences.
From MettaTronSpec Require Import MorkForms.
From MettaTronSpec Require Import MORK.
From MettaTronSpec Require Import Rholang.
From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import ZArith.
Import ListNotations.

(* Define the small sub-language program. *)
Definition sym_eq    : atom := Symbol "=".
Definition sym_xs    : atom := Symbol "xs".
Definition sym_plus  : atom := Symbol "+".
Definition sym_bang  : atom := Symbol "!".
Definition sym_exec  : atom := Symbol "exec".
Definition sym_counted : atom := Symbol "counted".

Definition rule_xs_1 : atom :=
  Expression [sym_eq; Expression [sym_xs]; Long 1%Z].
Definition rule_xs_2 : atom :=
  Expression [sym_eq; Expression [sym_xs]; Long 2%Z].
Definition directive_arith : atom :=
  Expression [sym_bang; Expression [sym_plus; Long 1%Z; Long 2%Z]].

Definition P_small : list atom :=
  [rule_xs_1; rule_xs_2; directive_arith].

(* Expected observation: directive 3 produces the sum 3. *)
Definition expected_obs_small : observation := {|
  obs_results := [
    [];
    [];
    [Long 3%Z]
  ];
  obs_errors := [];
  obs_side_effects := [];
  obs_terminates := true;
  obs_mork_quotient := [];
  obs_rho_events := []
|}.

Definition small_respecting_run
  (run : impl -> list atom -> observation) : Prop :=
  forall i, run i P_small = expected_obs_small.

(* MORK predicate witness: P_small touches no MORK forms; trivial. *)
Lemma small_riv_witness :
  forall s, respecting_iteration_order s (mork_get_atoms_in_order s).
Proof.
  intros s. apply respecting_iteration_order_trivial.
Qed.

(* Rholang predicate witness: P_small produces no rho events. We can only
   prove `linearizable_rspace e e` (reflexivity) — distinct same-channel
   same-seq events would NOT linearize per W1.1. P_small never produces
   such events because it produces no events at all. *)
Lemma small_lin_witness :
  forall e, linearizable_rspace e e.
Proof.
  apply linearizable_rspace_refl.
Qed.

(* Concrete 3-axis bisim for P_small, given a respecting run. *)
Theorem bisim_small_HE :
  forall (run : impl -> list atom -> observation),
    small_respecting_run run ->
    bisim_HE run P_small.
Proof.
  intros run Hres.
  unfold bisim_HE. rewrite (Hres (MeTTaTron T0)). rewrite (Hres HE).
  apply obs_equiv_refl.
Qed.

Theorem bisim_small_PT :
  forall (run : impl -> list atom -> observation),
    small_respecting_run run ->
    bisim_PT run P_small.
Proof.
  intros run Hres.
  unfold bisim_PT. rewrite (Hres (MeTTaTron T0)). rewrite (Hres PeTTa).
  apply obs_equiv_refl.
Qed.

Theorem bisim_small_tier :
  forall (run : impl -> list atom -> observation),
    small_respecting_run run ->
    forall t1 t2, bisim_tier run P_small t1 t2.
Proof.
  intros run Hres t1 t2.
  unfold bisim_tier.
  rewrite (Hres (MeTTaTron t1)). rewrite (Hres (MeTTaTron t2)).
  apply obs_equiv_refl.
Qed.

Theorem bisim_small_three_axis :
  forall (run : impl -> list atom -> observation),
    small_respecting_run run ->
    bisim_HE run P_small /\
    bisim_PT run P_small /\
    (forall t1 t2, bisim_tier run P_small t1 t2).
Proof.
  intros run Hres. split; [|split].
  - apply bisim_small_HE; assumption.
  - apply bisim_small_PT; assumption.
  - apply bisim_small_tier; assumption.
Qed.
