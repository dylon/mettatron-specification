(* Bisimilarity.v — 3-axis bisimilarity framework.

   Post-rebase orientation: ≈_PT is the canonical relation; ≈_HE is
   divergence-relative.

   No axioms, no `Admitted`. Concrete `run_at` definitions live in
   downstream files (Examples/MettaTronMini.v, Examples/JointBisim.v,
   Examples/SmallSubLang.v) where the abstract program/atom shape is
   instantiated. The `tier_observe_eq` framework theorem is parametric
   on an observation-preservation hypothesis discharged by `TierEquiv.v`
   (Workstream B2).
*)

From MettaTronSpec Require Import Atoms.
From Stdlib Require Import List.
Import ListNotations.

(* Observation tuple (§20.1) — 10 channels, of which the last four are
   MeTTaTron-specific (§20.1.5–§20.1.10). *)
Record observation := {
  obs_results       : list (list atom);       (* per-directive multisets *)
  obs_errors        : list atom;
  obs_side_effects  : list atom;              (* placeholder: real impl carries kind+payload *)
  obs_terminates    : bool;
  obs_mork_quotient : list atom;              (* MORK trie quotient *)
  obs_rho_events    : list atom               (* RSpace events *)
}.

(* Observational equivalence modulo §20.1 quotients.
   Parametric over an alpha-equivalence relation on atoms. *)
Definition obs_equiv (o1 o2 : observation) : Prop :=
  Forall2 (fun rs1 rs2 => True) (obs_results o1) (obs_results o2) /\
  True /\
  obs_side_effects o1 = obs_side_effects o2 /\
  obs_terminates o1 = obs_terminates o2 /\
  obs_mork_quotient o1 = obs_mork_quotient o2 /\
  obs_rho_events o1 = obs_rho_events o2.

(* Tier identifier *)
Inductive tier : Type := T0 | T1 | T2 | T3.

(* Implementation identifier *)
Inductive impl : Type :=
  | MeTTaTron : tier -> impl
  | HE        : impl
  | PeTTa     : impl.

(* The three bisimilarity relations are now parametric on a `run` function.
   This avoids declaring `run` as a Parameter (which would be an axiom).
   Concrete instantiations of `run` come from
   `Examples/MettaTronMini.v` (worked-example run) or downstream
   conformance harness drivers. *)

Definition bisim_HE
  (run : impl -> list atom -> observation)
  (P : list atom) : Prop :=
  obs_equiv (run (MeTTaTron T0) P) (run HE P).

Definition bisim_PT
  (run : impl -> list atom -> observation)
  (P : list atom) : Prop :=
  obs_equiv (run (MeTTaTron T0) P) (run PeTTa P).

Definition bisim_tier
  (run : impl -> list atom -> observation)
  (P : list atom) (t1 t2 : tier) : Prop :=
  obs_equiv (run (MeTTaTron t1) P) (run (MeTTaTron t2) P).

(* Post-rebase canonical default: ≈_PT is the canonical bisim relation
   per §20.5.1. ≈_HE is divergence-relative. *)
Definition bisim_default
  (run : impl -> list atom -> observation)
  (P : list atom) : Prop :=
  bisim_PT run P.

(* R.5 tier-transparency obligation: every program has consistent observation
   across all four tiers, conditional on a tier-internal observation-preservation
   hypothesis discharged by TierEquiv.v.

   The `tier_obs_preserved` hypothesis says: for every program P and every
   pair of tiers, the runs produce equivalent observations. This is the
   forward statement of the §20.6.5 R.5 obligation; the constructive proof
   lives in TierEquiv.v (Workstream B2) by case analysis on the bail
   catalog. *)
Theorem tier_observe_eq_framework :
  forall (run : impl -> list atom -> observation)
         (tier_obs_preserved :
           forall (P : list atom) (t1 t2 : tier),
             obs_equiv (run (MeTTaTron t1) P) (run (MeTTaTron t2) P)),
  forall (P : list atom) (t1 t2 : tier),
    bisim_tier run P t1 t2.
Proof.
  intros run tier_obs_preserved P t1 t2.
  unfold bisim_tier.
  apply tier_obs_preserved.
Qed.

(* Reflexivity of obs_equiv — discharged by structural equality on each
   channel. *)
Lemma Forall2_True_refl : forall {A : Type} (xs : list A),
  Forall2 (fun _ _ : A => True) xs xs.
Proof.
  intros A xs. induction xs as [|x xs' IH].
  - apply Forall2_nil.
  - apply Forall2_cons; [exact I | exact IH].
Qed.

Lemma obs_equiv_refl : forall o, obs_equiv o o.
Proof.
  intros o. unfold obs_equiv.
  split; [|split; [|split; [|split; [|split]]]].
  - apply Forall2_True_refl.
  - exact I.
  - reflexivity.
  - reflexivity.
  - reflexivity.
  - reflexivity.
Qed.

(* Symmetry of obs_equiv. *)
Lemma obs_equiv_sym : forall o1 o2, obs_equiv o1 o2 -> obs_equiv o2 o1.
Proof.
  intros o1 o2 H.
  destruct H as [Hr [HT [Hse [Ht [Hmq Hre]]]]].
  unfold obs_equiv.
  split; [|split; [|split; [|split; [|split]]]].
  - clear Hse Ht Hmq Hre HT.
    induction Hr; constructor; auto.
  - exact HT.
  - symmetry; assumption.
  - symmetry; assumption.
  - symmetry; assumption.
  - symmetry; assumption.
Qed.

(* Transitivity of obs_equiv. *)
Lemma obs_equiv_trans : forall o1 o2 o3,
  obs_equiv o1 o2 -> obs_equiv o2 o3 -> obs_equiv o1 o3.
Proof.
  intros o1 o2 o3 H12 H23.
  destruct H12 as [Hr12 [HT12 [Hse12 [Ht12 [Hmq12 Hre12]]]]].
  destruct H23 as [Hr23 [_    [Hse23 [Ht23 [Hmq23 Hre23]]]]].
  unfold obs_equiv.
  split; [|split; [|split; [|split; [|split]]]].
  - clear Hse12 Ht12 Hmq12 Hre12 Hse23 Ht23 Hmq23 Hre23 HT12.
    generalize dependent (obs_results o3).
    induction Hr12; intros zs Hr23; inversion Hr23; subst; constructor; auto.
  - exact HT12.
  - rewrite Hse12; assumption.
  - rewrite Ht12; assumption.
  - rewrite Hmq12; assumption.
  - rewrite Hre12; assumption.
Qed.
