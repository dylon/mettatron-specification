(* Examples/ArithBisim.v — Worked examples for Ext-3..Ext-6 arithmetic divergences.

   This file mechanizes the post-rebase classifications of the four
   arithmetic-axis Ext rows (App I §I.10.1):

   - Ext-3 (Empty annihilation, MTT-HE-003): feature-gated post-rebase.
   - Ext-4 (unary minus, MTT-HE-004): mettatron-semantic-extension.
   - Ext-5 (string lex compare, MTT-HE-005): mettatron-semantic-extension.
   - Ext-6 (Cartesian over nondet, MTT-HE-006): feature-gated post-rebase.

   No axioms, no `Admitted`. Reference: spec/14-stdlib-arithmetic.md,
   spec/I-divergences.md §I.10. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bisimilarity.
From MettaTronSpec Require Import HEDivergences.
From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import ZArith.
Import ListNotations.
Open Scope string_scope.

(* Each Ext row gets a worked-example program that exhibits the divergence. *)

(* Ext-3 worked example: !(+ Empty 5) *)
Definition ext3_program : list atom :=
  [Expression [Symbol "!"; Expression [Symbol "+"; EmptyAtom; Long (Z.of_nat 5)]]].

(* The post-rebase classification of MTT-HE-003 is C_feature_gated. *)
Lemma ext3_post_rebase_class :
  class_post_rebase_he_mtt MTT_HE_003 = C_feature_gated.
Proof. reflexivity. Qed.

(* Ext-4 worked example: !(- 5) *)
Definition ext4_program : list atom :=
  [Expression [Symbol "!"; Expression [Symbol "-"; Long (Z.of_nat 5)]]].

Lemma ext4_post_rebase_class :
  class_post_rebase_he_mtt MTT_HE_004 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

(* Ext-5 worked example: !(< "a" "b") *)
Definition ext5_program : list atom :=
  [Expression [Symbol "!"; Expression [Symbol "<"; StringAtom "a"; StringAtom "b"]]].

Lemma ext5_post_rebase_class :
  class_post_rebase_he_mtt MTT_HE_005 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

(* Ext-6 worked example: rule-defined nondet feeding +
   (= (xs) 1) (= (xs) 2) ! (+ (xs) 10)
   Result: T0 (canonical) drops via Prolog disjunction translation,
           HE-compat retains Cartesian fold producing {11, 12}. *)
Definition ext6_program : list atom :=
  [Expression [Symbol "="; Expression [Symbol "xs"]; Long (Z.of_nat 1)];
   Expression [Symbol "="; Expression [Symbol "xs"]; Long (Z.of_nat 2)];
   Expression [Symbol "!"; Expression [Symbol "+"; Expression [Symbol "xs"]; Long (Z.of_nat 10)]]].

Lemma ext6_post_rebase_class :
  class_post_rebase_he_mtt MTT_HE_006 = C_feature_gated.
Proof. reflexivity. Qed.

(* All four Ext rows reclassify under HE-compat: Ext-3/Ext-6 become
   feature-gated; Ext-4/Ext-5 stay as mettatron-semantic-extension because
   PT also has unary minus and string-lex compare. *)

Theorem ext_rows_post_rebase :
  class_post_rebase_he_mtt MTT_HE_003 = C_feature_gated /\
  class_post_rebase_he_mtt MTT_HE_004 = C_mettatron_semantic_extension /\
  class_post_rebase_he_mtt MTT_HE_005 = C_mettatron_semantic_extension /\
  class_post_rebase_he_mtt MTT_HE_006 = C_feature_gated.
Proof.
  repeat split; reflexivity.
Qed.

(* Reclassification check: Ext-3 and Ext-6 both flip to feature-gated. *)
Theorem ext3_ext6_reclassified :
  reclassified_post_rebase MTT_HE_003 = true /\
  reclassified_post_rebase MTT_HE_006 = true.
Proof.
  split; reflexivity.
Qed.
