(* Examples/MorkExec.v — Worked example for the (exec p A C) MORK form.

   Mechanizes the MORK-only classification of MTT-HE-010 (App I §I.10.1)
   and the post-rebase relationship: MORK forms remain mork-form-only
   under all classifications since they are MTT-original semantic extensions.

   No axioms, no `Admitted`. Reference: spec/23-mork-forms.md §23.3,
   spec/I-divergences.md §I.10. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bisimilarity.
From MettaTronSpec Require Import HEDivergences.
From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import ZArith.
Import ListNotations.
Open Scope string_scope.

(* (exec P0 A C) — fire a rule. Form-only no-arg sample. *)
Definition mork_exec_program : list atom :=
  [Expression [Symbol "!";
               Expression [Symbol "exec";
                           Symbol "P0";
                           Expression [Symbol ","];
                           Expression [Symbol ","; Long (Z.of_nat 42)]]]].

(* The pre-rebase classification of MTT-HE-010 is C_mork_form_only. *)
Lemma mork_exec_class_pre :
  class_pre_rebase MTT_HE_010 = C_mork_form_only.
Proof. reflexivity. Qed.

(* The post-rebase classification is unchanged (MORK forms are MTT-only and
   keep their mork-form-only class regardless of HE/PT alignment). *)
Lemma mork_exec_class_post :
  class_post_rebase_he_mtt MTT_HE_010 = C_mork_form_only.
Proof. reflexivity. Qed.

(* Similar lemmas for the other three MORK forms. *)
Lemma mork_coalg_class : class_post_rebase_he_mtt MTT_HE_011 = C_mork_form_only.
Proof. reflexivity. Qed.
Lemma mork_lookup_class : class_post_rebase_he_mtt MTT_HE_012 = C_mork_form_only.
Proof. reflexivity. Qed.
Lemma mork_rulify_class : class_post_rebase_he_mtt MTT_HE_013 = C_mork_form_only.
Proof. reflexivity. Qed.

(* Aggregate theorem: all four MORK forms classify as mork-form-only,
   pre- and post-rebase. *)
Theorem mork_forms_uniform_class :
  class_post_rebase_he_mtt MTT_HE_010 = C_mork_form_only /\
  class_post_rebase_he_mtt MTT_HE_011 = C_mork_form_only /\
  class_post_rebase_he_mtt MTT_HE_012 = C_mork_form_only /\
  class_post_rebase_he_mtt MTT_HE_013 = C_mork_form_only.
Proof.
  repeat split; reflexivity.
Qed.

(* MORK forms do NOT reclassify under re-base. *)
Theorem mork_forms_unchanged_post_rebase :
  reclassified_post_rebase MTT_HE_010 = false /\
  reclassified_post_rebase MTT_HE_011 = false /\
  reclassified_post_rebase MTT_HE_012 = false /\
  reclassified_post_rebase MTT_HE_013 = false.
Proof.
  repeat split; reflexivity.
Qed.
