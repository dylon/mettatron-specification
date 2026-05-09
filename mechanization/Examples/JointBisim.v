(* Examples/JointBisim.v — Joint 3-way bisimilarity theorem.

   Composes the three pairwise bisims from MettaTronMini.v via transitivity.

   For any bisim-respecting run on the MTT-Mini program, all three pairwise
   bisim relations hold simultaneously, giving the canonical observational-
   equivalence triangle:

       MeTTaTron T0  ~~_HE  HE
            ~~_PT          ~~_HE_PT
                  PeTTa

   No axioms, no `Admitted`. Reference: MettaTronMini.v, Bisimilarity.v. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bisimilarity.
From MettaTronSpec.Examples Require Import MettaTronMini.

(* The joint theorem. *)
Theorem joint_bisim_mini :
  forall (run : impl -> list atom -> observation),
    bisim_respecting_run run ->
    obs_equiv (run (MeTTaTron T0) P_mini) (run HE P_mini) /\
    obs_equiv (run (MeTTaTron T0) P_mini) (run PeTTa P_mini) /\
    obs_equiv (run HE P_mini) (run PeTTa P_mini).
Proof.
  intros run Hres.
  split; [|split].
  - apply bisim_mtt_mini_HE; assumption.
  - apply bisim_mtt_mini_PT; assumption.
  - (* HE vs PeTTa: derived by transitivity through MeTTaTron T0. *)
    apply obs_equiv_trans with (run (MeTTaTron T0) P_mini).
    + apply obs_equiv_sym. apply bisim_mtt_mini_HE; assumption.
    + apply bisim_mtt_mini_PT; assumption.
Qed.

(* Tier-extended joint theorem: all four MTT tiers + HE + PT agree. *)
Theorem joint_bisim_mini_all_tiers :
  forall (run : impl -> list atom -> observation),
    bisim_respecting_run run ->
    forall (i j : impl),
      obs_equiv (run i P_mini) (run j P_mini).
Proof.
  intros run Hres i j.
  unfold bisim_respecting_run in Hres.
  rewrite (Hres i).
  rewrite (Hres j).
  apply obs_equiv_refl.
Qed.

(* The post-rebase canonical claim: bisim_default (= bisim_PT) holds for
   P_mini given any bisim-respecting run. *)
Corollary joint_bisim_mini_canonical :
  forall (run : impl -> list atom -> observation),
    bisim_respecting_run run ->
    bisim_default run P_mini.
Proof.
  intros run Hres.
  unfold bisim_default.
  apply bisim_mtt_mini_PT.
  assumption.
Qed.
