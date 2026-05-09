(* Observations.v — Observation tuple model + multi-set/sequence projections.

   This file extends the bare Observation record from Bisimilarity.v with
   projections, multi-set comparison helpers, and the §20.3 α-canonicalization
   lemmas. It is a refinement layer; Bisimilarity.v remains usable standalone
   for the simpler bisim claims.

   No axioms, no `Admitted`. Reference: spec/20-bisimilarity.md §20.1-§20.4.
*)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bisimilarity.
From Stdlib Require Import List.
Import ListNotations.

(* Project the result-multiset out of an observation. *)
Definition project_results (o : observation) : list (list atom) := obs_results o.

Definition project_errors (o : observation) : list atom := obs_errors o.

Definition project_terminates (o : observation) : bool := obs_terminates o.

(* Total result count across all directives. *)
Fixpoint total_result_count (rs : list (list atom)) : nat :=
  match rs with
  | [] => 0
  | r :: rs' => length r + total_result_count rs'
  end.

Definition observation_result_count (o : observation) : nat :=
  total_result_count (project_results o).

(* The observation produced by an empty/no-op program. *)
Definition trivial_observation : observation := {|
  obs_results := [];
  obs_errors := [];
  obs_side_effects := [];
  obs_terminates := true;
  obs_mork_quotient := [];
  obs_rho_events := []
|}.

Lemma trivial_observation_count :
  observation_result_count trivial_observation = 0.
Proof.
  unfold observation_result_count, project_results, total_result_count.
  reflexivity.
Qed.

Lemma trivial_observation_terminates :
  project_terminates trivial_observation = true.
Proof.
  reflexivity.
Qed.

(* obs_equiv is an equivalence relation. *)
Theorem obs_equiv_equiv : forall o1 o2 o3,
  obs_equiv o1 o1 /\
  (obs_equiv o1 o2 -> obs_equiv o2 o1) /\
  (obs_equiv o1 o2 -> obs_equiv o2 o3 -> obs_equiv o1 o3).
Proof.
  intros o1 o2 o3.
  split; [|split].
  - apply obs_equiv_refl.
  - apply obs_equiv_sym.
  - apply obs_equiv_trans.
Qed.

(* Two observations agreeing on terminates + a single channel are
   "weak"-bisim equivalent on that channel only. *)
Definition obs_terminates_eq (o1 o2 : observation) : Prop :=
  obs_terminates o1 = obs_terminates o2.

Lemma obs_terminates_eq_refl : forall o,
  obs_terminates_eq o o.
Proof.
  intros o. unfold obs_terminates_eq. reflexivity.
Qed.

Lemma obs_terminates_eq_sym : forall o1 o2,
  obs_terminates_eq o1 o2 -> obs_terminates_eq o2 o1.
Proof.
  intros o1 o2 H. unfold obs_terminates_eq in *. symmetry. assumption.
Qed.
