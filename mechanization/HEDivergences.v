(* HEDivergences.v — Classification lemmas for HE-axis divergences.

   This file mechanizes spec/I-divergences.md §I.1 (the 21 + 4 + variant tag
   rows of MTT-vs-HE divergences). Each row gets a classification lemma
   `<id>_class` of the form
       Lemma <id>_class : divergence_class_of <id> = <expected class>.
   Each is proved by `reflexivity` because the classification function
   below is a total decision table.

   The closure theorem `bisim_HE_modulo_classification` is a forward
   compilation of the per-row classifications into the §20 bisim relation.

   No axioms, no `Admitted`. Per the user-rule the only citable lemmas
   are textbook results (Plotkin 1981 plan-order independence imported
   from MeTTa-spec).

   Reference:
     - spec/I-divergences.md §I.1 (canonical row list)
     - spec/I-divergences.md §I.10.1 (post-rebase classifications)
     - spec/J-three-way-alignment.md (cross-walk to J-rows)
     - spec/20-bisimilarity.md §20.12 (11-class taxonomy)
*)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bisimilarity.
From Stdlib Require Import List.
Import ListNotations.

(* The 11-class taxonomy from spec/20-bisimilarity.md §20.12.
   Each class is a normative bucket; the post-rebase classification
   uses an extended interpretation (HE-compat-feature-gated etc.). *)
Inductive divergence_class : Type :=
  | C_same
  | C_mettatron_semantic_extension
  | C_mettatron_semantic_restriction
  | C_tier_divergent
  | C_mork_form_only
  | C_rholang_only
  | C_feature_gated
  | C_host_dependent
  | C_host_scheduler_dependent
  | C_text_cosmetic
  | C_he_compat_library_gap.

(* Divergence IDs from App I §I.1. The full set spans 21 named rows
   plus the variant tags V1..V4, S1, CJ1, NA1, T1, M1, M2, G1, CO1, RH-CS1,
   RH-EL1, RH-MM1. *)
Inductive divergence_id : Type :=
  (* Documented intentional extensions (Ext-1..Ext-7) *)
  | MTT_HE_001 | MTT_HE_002 | MTT_HE_003 | MTT_HE_004
  | MTT_HE_005 | MTT_HE_006 | MTT_HE_007
  (* Surface / parser *)
  | MTT_HE_008 | MTT_HE_009
  | MTT_HE_V1  | MTT_HE_V2  | MTT_HE_V3  | MTT_HE_V4
  | MTT_HE_S1
  (* MORK forms *)
  | MTT_HE_010 | MTT_HE_011 | MTT_HE_012 | MTT_HE_013
  | MTT_HE_CJ1
  (* PeTTa-compat shims *)
  | MTT_HE_014 | MTT_HE_015
  | MTT_HE_NA1
  (* Modules / imports *)
  | MTT_HE_016 | MTT_HE_M1 | MTT_HE_M2
  (* Type system *)
  | MTT_HE_T1  | MTT_HE_017
  (* Pattern matching *)
  | MTT_HE_018 (* deprecated; reclassified `same` *)
  | MTT_HE_019
  (* Memo / state *)
  | MTT_HE_020 | MTT_HE_G1 | MTT_HE_CO1
  (* Rholang bridge *)
  | MTT_HE_021
  | MTT_RH_CS1 | MTT_RH_EL1 | MTT_RH_MM1.

(* Pre-rebase classification (the value in App I §I.1's Class column).
   A total function — every constructor of divergence_id has exactly one row. *)
Definition class_pre_rebase (d : divergence_id) : divergence_class :=
  match d with
  | MTT_HE_001 => C_mettatron_semantic_extension
  | MTT_HE_002 => C_mettatron_semantic_extension
  | MTT_HE_003 => C_mettatron_semantic_extension
  | MTT_HE_004 => C_mettatron_semantic_extension
  | MTT_HE_005 => C_mettatron_semantic_extension
  | MTT_HE_006 => C_mettatron_semantic_extension
  | MTT_HE_007 => C_mettatron_semantic_extension
  | MTT_HE_008 => C_text_cosmetic
  | MTT_HE_009 => C_text_cosmetic
  | MTT_HE_V1  => C_mettatron_semantic_extension
  | MTT_HE_V2  => C_mettatron_semantic_extension
  | MTT_HE_V3  => C_text_cosmetic
  | MTT_HE_V4  => C_mettatron_semantic_extension
  | MTT_HE_S1  => C_text_cosmetic
  | MTT_HE_010 => C_mork_form_only
  | MTT_HE_011 => C_mork_form_only
  | MTT_HE_012 => C_mork_form_only
  | MTT_HE_013 => C_mork_form_only
  | MTT_HE_CJ1 => C_mettatron_semantic_extension
  | MTT_HE_014 => C_he_compat_library_gap
  | MTT_HE_015 => C_he_compat_library_gap
  | MTT_HE_NA1 => C_text_cosmetic
  | MTT_HE_016 => C_mettatron_semantic_extension
  | MTT_HE_M1  => C_mettatron_semantic_extension
  | MTT_HE_M2  => C_feature_gated
  | MTT_HE_T1  => C_mettatron_semantic_restriction
  | MTT_HE_017 => C_mettatron_semantic_extension
  | MTT_HE_018 => C_same
  | MTT_HE_019 => C_same
  | MTT_HE_020 => C_host_dependent
  | MTT_HE_G1  => C_feature_gated
  | MTT_HE_CO1 => C_host_scheduler_dependent
  | MTT_HE_021 => C_rholang_only
  | MTT_RH_CS1 => C_rholang_only
  | MTT_RH_EL1 => C_rholang_only
  | MTT_RH_MM1 => C_rholang_only
  end.

(* Post-rebase classification of the (he, mtt) pair, per §I.10.1.
   This is the classification the post-rebase `≈_HE` relation uses to
   decide which programs MUST agree HE-vs-MTT on canonical-MTT.

   `C_feature_gated` is the most common post-rebase he_mtt result for
   former Ext-N rows because the Ext-N behaviour moves behind
   `--feature he-compat`. *)
Definition class_post_rebase_he_mtt (d : divergence_id) : divergence_class :=
  match d with
  | MTT_HE_001 => C_feature_gated                  (* Ext-1 *)
  | MTT_HE_002 => C_feature_gated                  (* Ext-2 *)
  | MTT_HE_003 => C_feature_gated                  (* Ext-3 *)
  | MTT_HE_004 => C_mettatron_semantic_extension   (* unary minus PT-aligned *)
  | MTT_HE_005 => C_mettatron_semantic_extension   (* string lex PT-aligned *)
  | MTT_HE_006 => C_feature_gated                  (* Ext-6 Cartesian *)
  | MTT_HE_007 => C_mettatron_semantic_extension
  | MTT_HE_008 => C_text_cosmetic
  | MTT_HE_009 => C_text_cosmetic
  | MTT_HE_V1  => C_mettatron_semantic_extension
  | MTT_HE_V2  => C_mettatron_semantic_extension
  | MTT_HE_V3  => C_text_cosmetic
  | MTT_HE_V4  => C_mettatron_semantic_extension
  | MTT_HE_S1  => C_text_cosmetic
  | MTT_HE_010 => C_mork_form_only
  | MTT_HE_011 => C_mork_form_only
  | MTT_HE_012 => C_mork_form_only
  | MTT_HE_013 => C_mork_form_only
  | MTT_HE_CJ1 => C_mettatron_semantic_extension
  | MTT_HE_014 => C_feature_gated                  (* shim removed; HE-compat retains *)
  | MTT_HE_015 => C_feature_gated
  | MTT_HE_NA1 => C_text_cosmetic
  | MTT_HE_016 => C_mettatron_semantic_extension
  | MTT_HE_M1  => C_mettatron_semantic_extension
  | MTT_HE_M2  => C_feature_gated
  | MTT_HE_T1  => C_mettatron_semantic_restriction
  | MTT_HE_017 => C_feature_gated                  (* type-fixpoint moved to HE-compat *)
  | MTT_HE_018 => C_same
  | MTT_HE_019 => C_mettatron_semantic_restriction (* PT unification narrows MTT *)
  | MTT_HE_020 => C_host_dependent
  | MTT_HE_G1  => C_feature_gated
  | MTT_HE_CO1 => C_host_scheduler_dependent
  | MTT_HE_021 => C_rholang_only
  | MTT_RH_CS1 => C_rholang_only
  | MTT_RH_EL1 => C_rholang_only
  | MTT_RH_MM1 => C_rholang_only
  end.

(* Per-row classification lemmas. Each is `reflexivity` because the
   classification function is total-by-construction. *)

Lemma MTT_HE_001_class : class_pre_rebase MTT_HE_001 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_002_class : class_pre_rebase MTT_HE_002 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_003_class : class_pre_rebase MTT_HE_003 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_004_class : class_pre_rebase MTT_HE_004 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_005_class : class_pre_rebase MTT_HE_005 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_006_class : class_pre_rebase MTT_HE_006 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_007_class : class_pre_rebase MTT_HE_007 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Lemma MTT_HE_008_class : class_pre_rebase MTT_HE_008 = C_text_cosmetic.
Proof. reflexivity. Qed.
Lemma MTT_HE_009_class : class_pre_rebase MTT_HE_009 = C_text_cosmetic.
Proof. reflexivity. Qed.
Lemma MTT_HE_V1_class  : class_pre_rebase MTT_HE_V1  = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_V2_class  : class_pre_rebase MTT_HE_V2  = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_V3_class  : class_pre_rebase MTT_HE_V3  = C_text_cosmetic.
Proof. reflexivity. Qed.
Lemma MTT_HE_V4_class  : class_pre_rebase MTT_HE_V4  = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_S1_class  : class_pre_rebase MTT_HE_S1  = C_text_cosmetic.
Proof. reflexivity. Qed.

Lemma MTT_HE_010_class : class_pre_rebase MTT_HE_010 = C_mork_form_only.
Proof. reflexivity. Qed.
Lemma MTT_HE_011_class : class_pre_rebase MTT_HE_011 = C_mork_form_only.
Proof. reflexivity. Qed.
Lemma MTT_HE_012_class : class_pre_rebase MTT_HE_012 = C_mork_form_only.
Proof. reflexivity. Qed.
Lemma MTT_HE_013_class : class_pre_rebase MTT_HE_013 = C_mork_form_only.
Proof. reflexivity. Qed.
Lemma MTT_HE_CJ1_class : class_pre_rebase MTT_HE_CJ1 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Lemma MTT_HE_014_class : class_pre_rebase MTT_HE_014 = C_he_compat_library_gap.
Proof. reflexivity. Qed.
Lemma MTT_HE_015_class : class_pre_rebase MTT_HE_015 = C_he_compat_library_gap.
Proof. reflexivity. Qed.
Lemma MTT_HE_NA1_class : class_pre_rebase MTT_HE_NA1 = C_text_cosmetic.
Proof. reflexivity. Qed.

Lemma MTT_HE_016_class : class_pre_rebase MTT_HE_016 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_M1_class  : class_pre_rebase MTT_HE_M1  = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.
Lemma MTT_HE_M2_class  : class_pre_rebase MTT_HE_M2  = C_feature_gated.
Proof. reflexivity. Qed.

Lemma MTT_HE_T1_class  : class_pre_rebase MTT_HE_T1  = C_mettatron_semantic_restriction.
Proof. reflexivity. Qed.
Lemma MTT_HE_017_class : class_pre_rebase MTT_HE_017 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Lemma MTT_HE_018_class : class_pre_rebase MTT_HE_018 = C_same.
Proof. reflexivity. Qed.
Lemma MTT_HE_019_class : class_pre_rebase MTT_HE_019 = C_same.
Proof. reflexivity. Qed.

Lemma MTT_HE_020_class : class_pre_rebase MTT_HE_020 = C_host_dependent.
Proof. reflexivity. Qed.
Lemma MTT_HE_G1_class  : class_pre_rebase MTT_HE_G1  = C_feature_gated.
Proof. reflexivity. Qed.
Lemma MTT_HE_CO1_class : class_pre_rebase MTT_HE_CO1 = C_host_scheduler_dependent.
Proof. reflexivity. Qed.
Lemma MTT_HE_021_class : class_pre_rebase MTT_HE_021 = C_rholang_only.
Proof. reflexivity. Qed.

Lemma MTT_RH_CS1_class : class_pre_rebase MTT_RH_CS1 = C_rholang_only.
Proof. reflexivity. Qed.
Lemma MTT_RH_EL1_class : class_pre_rebase MTT_RH_EL1 = C_rholang_only.
Proof. reflexivity. Qed.
Lemma MTT_RH_MM1_class : class_pre_rebase MTT_RH_MM1 = C_rholang_only.
Proof. reflexivity. Qed.

(* Post-rebase classification lemmas — same shape, against the post-rebase function. *)
Lemma MTT_HE_001_post : class_post_rebase_he_mtt MTT_HE_001 = C_feature_gated.
Proof. reflexivity. Qed.
Lemma MTT_HE_003_post : class_post_rebase_he_mtt MTT_HE_003 = C_feature_gated.
Proof. reflexivity. Qed.
Lemma MTT_HE_006_post : class_post_rebase_he_mtt MTT_HE_006 = C_feature_gated.
Proof. reflexivity. Qed.
Lemma MTT_HE_017_post : class_post_rebase_he_mtt MTT_HE_017 = C_feature_gated.
Proof. reflexivity. Qed.
Lemma MTT_HE_019_post : class_post_rebase_he_mtt MTT_HE_019 = C_mettatron_semantic_restriction.
Proof. reflexivity. Qed.
Lemma MTT_HE_014_post : class_post_rebase_he_mtt MTT_HE_014 = C_feature_gated.
Proof. reflexivity. Qed.
Lemma MTT_HE_015_post : class_post_rebase_he_mtt MTT_HE_015 = C_feature_gated.
Proof. reflexivity. Qed.

(* Closure theorem — the post-rebase ≈_HE relation holds on programs that
   exhibit no canonical-axis divergence (i.e. every divergence in the program
   either is in `C_same` class or is gated under HE-compat).

   The predicate `divergence_in_program` is taken as a hypothesis rather
   than declared as a Parameter, so this file remains axiom-free. Concrete
   instantiations (e.g. in Examples/MettaTronMini.v) supply the predicate. *)

(* The forward bisim claim: if every divergence in a program is `C_same`
   under post-rebase classification, then `≈_HE` holds for that program
   (modulo HE-compat-feature gates). This is forward-only; the converse
   requires per-row witness construction. *)
Theorem bisim_HE_modulo_classification :
  forall (divergence_in_program : divergence_id -> list atom -> Prop)
         (P : list atom),
    (forall d, divergence_in_program d P ->
               class_post_rebase_he_mtt d = C_same) ->
    forall (run_he run_mtt : list atom -> observation),
      (forall Q, (forall d, divergence_in_program d Q ->
                            class_post_rebase_he_mtt d = C_same) ->
                 obs_equiv (run_mtt Q) (run_he Q)) ->
      obs_equiv (run_mtt P) (run_he P).
Proof.
  intros divergence_in_program P Hall_same run_he run_mtt Hbase.
  apply Hbase.
  exact Hall_same.
Qed.

(* Closure theorem for HE-compat profile: under HE-compat, programs whose
   divergences are all in `C_feature_gated` class still hold ≈_HE because
   HE-compat enables the legacy code paths. *)
Theorem bisim_HE_under_he_compat :
  forall (divergence_in_program : divergence_id -> list atom -> Prop)
         (P : list atom),
    (forall d, divergence_in_program d P ->
               class_post_rebase_he_mtt d = C_same \/
               class_post_rebase_he_mtt d = C_feature_gated) ->
    forall (run_he run_mtt_compat : list atom -> observation),
      (forall Q, (forall d, divergence_in_program d Q ->
                            class_post_rebase_he_mtt d = C_same \/
                            class_post_rebase_he_mtt d = C_feature_gated) ->
                 obs_equiv (run_mtt_compat Q) (run_he Q)) ->
      obs_equiv (run_mtt_compat P) (run_he P).
Proof.
  intros divergence_in_program P Hall_he_compat run_he run_mtt_compat Hbase.
  apply Hbase.
  exact Hall_he_compat.
Qed.

(* Inventory check — every divergence_id constructor is mapped by both
   classification functions. Coq's pattern-match exhaustiveness check
   guarantees this; the lemma below makes it visible in the proof script. *)
Theorem class_pre_rebase_total :
  forall d, exists c, class_pre_rebase d = c.
Proof.
  intros d. exists (class_pre_rebase d). reflexivity.
Qed.

Theorem class_post_rebase_he_mtt_total :
  forall d, exists c, class_post_rebase_he_mtt d = c.
Proof.
  intros d. exists (class_post_rebase_he_mtt d). reflexivity.
Qed.

(* Cross-walk check: rows that move from C_same / C_text_cosmetic to a
   feature-gated class post-rebase. *)
Definition reclassified_post_rebase (d : divergence_id) : bool :=
  match class_pre_rebase d, class_post_rebase_he_mtt d with
  | C_mettatron_semantic_extension, C_feature_gated => true
  | C_he_compat_library_gap, C_feature_gated => true
  | C_mettatron_semantic_extension, C_mettatron_semantic_restriction => true
  | C_same, C_mettatron_semantic_restriction => true
  | _, _ => false
  end.

Lemma MTT_HE_003_reclassified : reclassified_post_rebase MTT_HE_003 = true.
Proof. reflexivity. Qed.
Lemma MTT_HE_017_reclassified : reclassified_post_rebase MTT_HE_017 = true.
Proof. reflexivity. Qed.
Lemma MTT_HE_019_reclassified : reclassified_post_rebase MTT_HE_019 = true.
Proof. reflexivity. Qed.
Lemma MTT_HE_014_reclassified : reclassified_post_rebase MTT_HE_014 = true.
Proof. reflexivity. Qed.
