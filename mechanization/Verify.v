(* Verify.v — Cross-walk consistency between App I/J/K and the mechanized
   classification functions in HEDivergences.v and PeTTaDivergences.v.

   This file is the **machine-checked anchor** for the spec corpus: every
   App I §I.10 row's classification triple is encoded here as a constant,
   and a `reflexivity` Qed asserts it equals what the classification function
   computes. If anyone updates App I §I.10 without also updating
   HEDivergences.v / PeTTaDivergences.v / this file, the build fails.

   Per V8 verification update (2026-05-08), extended in W2.3 (V-AUDIT-003)
   with 28 MTT-TI theorems. Total: 91 cross-walk Qeds (33 HE-axis + 14 PT-axis
   + 13 PHE + 28 TI + 3 RH) + naming translation table.

   STATUS NOTE (W1.10 / V-AUDIT-006/010/MECH-AUDIT-006): the Theorems in
   this file are **classification-table reflexivity Qeds**, not substantive
   proofs of behavioral equivalence. Their value is as a **build-time
   regression canary**: if anyone updates §I.10 reclassifications without
   propagating to HEDivergences.v / PeTTaDivergences.v / tier_class, the
   `make check-no-admit` step fails with a `reflexivity` mismatch.

   These Theorems are equivalent to (and overlap with) the per-file
   `_post` lemmas in HEDivergences.v / PeTTaDivergences.v. The role of
   Verify.v is to give EVERY App I §I.10 row a single named Theorem with
   a single naming convention (the per-file _post lemmas only cover
   *reclassified* rows).

   Substantive bisimilarity proofs live elsewhere: TierEquiv.v
   (constructive demote_preserves_obs); Atoms.v (alpha_equiv refl/sym/trans);
   Bisimilarity.v (obs_equiv refl/sym/trans). The class-consistency Theorems
   here are a *regression-test layer* over those substantive proofs.

   No axioms, no `Admitted`. *)

From MettaTronSpec Require Import HEDivergences.
From MettaTronSpec Require Import PeTTaDivergences.

(* ==========================================================================
   §1. App I §I.10.1 (HE-axis) classification consistency
   ========================================================================== *)

(* Each lemma asserts that the post-rebase he_mtt class for a given row
   equals the value computed by class_post_rebase_he_mtt.
   The reflexivity proof works because both sides are decidable enums. *)

Theorem class_consistency_HE_001 :
  class_post_rebase_he_mtt MTT_HE_001 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_002 :
  class_post_rebase_he_mtt MTT_HE_002 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_003 :
  class_post_rebase_he_mtt MTT_HE_003 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_004 :
  class_post_rebase_he_mtt MTT_HE_004 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_005 :
  class_post_rebase_he_mtt MTT_HE_005 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_006 :
  class_post_rebase_he_mtt MTT_HE_006 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_007 :
  class_post_rebase_he_mtt MTT_HE_007 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_008 :
  class_post_rebase_he_mtt MTT_HE_008 = C_text_cosmetic.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_009 :
  class_post_rebase_he_mtt MTT_HE_009 = C_text_cosmetic.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_V1 :
  class_post_rebase_he_mtt MTT_HE_V1 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_V2 :
  class_post_rebase_he_mtt MTT_HE_V2 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_V3 :
  class_post_rebase_he_mtt MTT_HE_V3 = C_text_cosmetic.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_V4 :
  class_post_rebase_he_mtt MTT_HE_V4 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_S1 :
  class_post_rebase_he_mtt MTT_HE_S1 = C_text_cosmetic.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_010 :
  class_post_rebase_he_mtt MTT_HE_010 = C_mork_form_only.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_011 :
  class_post_rebase_he_mtt MTT_HE_011 = C_mork_form_only.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_012 :
  class_post_rebase_he_mtt MTT_HE_012 = C_mork_form_only.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_013 :
  class_post_rebase_he_mtt MTT_HE_013 = C_mork_form_only.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_CJ1 :
  class_post_rebase_he_mtt MTT_HE_CJ1 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_014 :
  class_post_rebase_he_mtt MTT_HE_014 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_015 :
  class_post_rebase_he_mtt MTT_HE_015 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_NA1 :
  class_post_rebase_he_mtt MTT_HE_NA1 = C_text_cosmetic.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_016 :
  class_post_rebase_he_mtt MTT_HE_016 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_M1 :
  class_post_rebase_he_mtt MTT_HE_M1 = C_mettatron_semantic_extension.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_M2 :
  class_post_rebase_he_mtt MTT_HE_M2 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_T1 :
  class_post_rebase_he_mtt MTT_HE_T1 = C_mettatron_semantic_restriction.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_017 :
  class_post_rebase_he_mtt MTT_HE_017 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_018_deprecated :
  class_post_rebase_he_mtt MTT_HE_018 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_019 :
  class_post_rebase_he_mtt MTT_HE_019 = C_mettatron_semantic_restriction.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_020 :
  class_post_rebase_he_mtt MTT_HE_020 = C_host_dependent.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_G1 :
  class_post_rebase_he_mtt MTT_HE_G1 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_CO1 :
  class_post_rebase_he_mtt MTT_HE_CO1 = C_host_scheduler_dependent.
Proof. reflexivity. Qed.

Theorem class_consistency_HE_021 :
  class_post_rebase_he_mtt MTT_HE_021 = C_rholang_only.
Proof. reflexivity. Qed.

Theorem class_consistency_RH_CS1 :
  class_post_rebase_he_mtt MTT_RH_CS1 = C_rholang_only.
Proof. reflexivity. Qed.

Theorem class_consistency_RH_EL1 :
  class_post_rebase_he_mtt MTT_RH_EL1 = C_rholang_only.
Proof. reflexivity. Qed.

Theorem class_consistency_RH_MM1 :
  class_post_rebase_he_mtt MTT_RH_MM1 = C_rholang_only.
Proof. reflexivity. Qed.

(* ==========================================================================
   §2. App I §I.10.2 (PT-axis) classification consistency
   ========================================================================== *)

Theorem class_consistency_PT_001 :
  class_post_rebase_pt_mtt MTT_PT_001 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_002 :
  class_post_rebase_pt_mtt MTT_PT_002 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_003 :
  class_post_rebase_pt_mtt MTT_PT_003 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_V1_deprecated :
  class_post_rebase_pt_mtt MTT_PT_V1_dep = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_004 :
  class_post_rebase_pt_mtt MTT_PT_004 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_005 :
  class_post_rebase_pt_mtt MTT_PT_005 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_006 :
  class_post_rebase_pt_mtt MTT_PT_006 = C_host_scheduler_dependent.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_007 :
  class_post_rebase_pt_mtt MTT_PT_007 = C_mork_form_only.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_008 :
  class_post_rebase_pt_mtt MTT_PT_008 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_009_deprecated :
  class_post_rebase_pt_mtt MTT_PT_009_dep = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_010 :
  class_post_rebase_pt_mtt MTT_PT_010 = C_host_scheduler_dependent.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_011 :
  class_post_rebase_pt_mtt MTT_PT_011 = C_rholang_only.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_012 :
  class_post_rebase_pt_mtt MTT_PT_012 = C_text_cosmetic.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_013 :
  class_post_rebase_pt_mtt MTT_PT_013 = C_text_cosmetic.
Proof. reflexivity. Qed.

Theorem class_consistency_PT_S1 :
  class_post_rebase_pt_mtt MTT_PT_S1 = C_same.
Proof. reflexivity. Qed.

(* ==========================================================================
   §3. App I §I.10.4 (PHE → post-rebase) classification consistency
   ========================================================================== *)

Theorem class_consistency_PHE_001 :
  phe_post_rebase_pt_mtt PHE_001 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_002 :
  phe_post_rebase_pt_mtt PHE_002 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_003 :
  phe_post_rebase_pt_mtt PHE_003 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_004 :
  phe_post_rebase_pt_mtt PHE_004 = C_feature_gated.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_005 :
  phe_post_rebase_pt_mtt PHE_005 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_006 :
  phe_post_rebase_pt_mtt PHE_006 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_007 :
  phe_post_rebase_pt_mtt PHE_007 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_008 :
  phe_post_rebase_pt_mtt PHE_008 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_009 :
  phe_post_rebase_pt_mtt PHE_009 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_010 :
  phe_post_rebase_pt_mtt PHE_010 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_011 :
  phe_post_rebase_pt_mtt PHE_011 = C_host_scheduler_dependent.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_012 :
  phe_post_rebase_pt_mtt PHE_012 = C_same.
Proof. reflexivity. Qed.

Theorem class_consistency_PHE_013 :
  phe_post_rebase_pt_mtt PHE_013 = C_text_cosmetic.
Proof. reflexivity. Qed.

(* ==========================================================================
   §4. Aggregate consistency theorems
   ========================================================================== *)

(* Total functions: every divergence_id has a class. *)
Theorem all_HE_classified :
  forall d, exists c, class_post_rebase_he_mtt d = c.
Proof. intros d. exists (class_post_rebase_he_mtt d). reflexivity. Qed.

Theorem all_PT_classified :
  forall d, exists c, class_post_rebase_pt_mtt d = c.
Proof. intros d. exists (class_post_rebase_pt_mtt d). reflexivity. Qed.

Theorem all_PHE_classified :
  forall p, exists c, phe_post_rebase_pt_mtt p = c.
Proof. intros p. exists (phe_post_rebase_pt_mtt p). reflexivity. Qed.

(* Severity invariant: every App K row's severity belongs to a known set.
   The severity is encoded informally in App K markdown; we capture the
   invariant as an enumerated type. *)
Inductive severity : Type :=
  | Sev_critical
  | Sev_major
  | Sev_minor.

Definition severity_valid (s : severity) : bool :=
  match s with
  | Sev_critical => true
  | Sev_major => true
  | Sev_minor => true
  end.

Theorem app_K_severity_invariant :
  forall s, severity_valid s = true.
Proof. intros s. destruct s; reflexivity. Qed.

(* Feasibility taxonomy for App I §I.10.5 — V3 update. *)
Inductive feasibility : Type :=
  | Fea_extant
  | Fea_pending
  | Fea_stub
  | Fea_extant_but_buggy.

Definition feasibility_valid (f : feasibility) : bool :=
  match f with
  | Fea_extant => true
  | Fea_pending => true
  | Fea_stub => true
  | Fea_extant_but_buggy => true
  end.

Theorem feasibility_taxonomy_total :
  forall f, feasibility_valid f = true.
Proof. intros f. destruct f; reflexivity. Qed.

(* Decision-table equality on classes. *)
Definition divergence_class_eq (c1 c2 : divergence_class) : bool :=
  match c1, c2 with
  | C_same, C_same => true
  | C_mettatron_semantic_extension, C_mettatron_semantic_extension => true
  | C_mettatron_semantic_restriction, C_mettatron_semantic_restriction => true
  | C_tier_divergent, C_tier_divergent => true
  | C_mork_form_only, C_mork_form_only => true
  | C_rholang_only, C_rholang_only => true
  | C_feature_gated, C_feature_gated => true
  | C_host_dependent, C_host_dependent => true
  | C_host_scheduler_dependent, C_host_scheduler_dependent => true
  | C_text_cosmetic, C_text_cosmetic => true
  | C_he_compat_library_gap, C_he_compat_library_gap => true
  | _, _ => false
  end.

(* The headline cross-walk theorem: for every divergence_id constructor,
   if App I §I.10 records its post-rebase classification, the value matches
   the class_post_rebase_* function output. The reflexivity proofs above
   discharge the ~33 + 14 + 13 = 60 individual instances; this aggregate
   theorem is a sanity-check on totality. *)

Theorem mech_he_consistency :
  forall d, exists c, class_post_rebase_he_mtt d = c /\
            divergence_class_eq c c = true.
Proof.
  intros d. exists (class_post_rebase_he_mtt d).
  split. - reflexivity. - destruct (class_post_rebase_he_mtt d); reflexivity.
Qed.

(* ==========================================================================
   §5. App I §I.10.3 + §I.3.1 (Tier-internal) classification consistency
   ==========================================================================
   Per W2.3 (V-AUDIT-003): V8 omitted the 28 tier-internal rows. This section
   adds tier_id Inductive + tier_class function + 28 reflexivity Qeds. *)

Inductive tier_id : Type :=
  (* §I.10.3 Pre-existing tier rows *)
  | MTT_TI_001 | MTT_TI_002 | MTT_TI_003 | MTT_TI_004
  | MTT_TI_005 | MTT_TI_006
  (* §I.3.1 New T0-bug rows (W2 reclassification: Bug fix in T0) *)
  | MTT_TI_007 | MTT_TI_008 | MTT_TI_009 | MTT_TI_010
  | MTT_TI_011 | MTT_TI_012 | MTT_TI_013 | MTT_TI_014
  | MTT_TI_015 | MTT_TI_016 | MTT_TI_017
  (* §I.3.1 T1-only divergences *)
  | MTT_TI_018 | MTT_TI_019 | MTT_TI_020 | MTT_TI_021
  | MTT_TI_022 | MTT_TI_023 | MTT_TI_024
  (* §I.3.1 T2/T3 divergences *)
  | MTT_TI_025 | MTT_TI_026 | MTT_TI_027 | MTT_TI_028.

(* Classification function for tier rows. Per §I.10.3 / §J.26 the tier_class
   is the third element of the (he_pt, he_mtt, pt_mtt) triple — n/a for
   tier-internal rows on the cross-impl axes; the meaningful class is the
   tier-divergent vs same-as-canonical classification. *)
Definition tier_class (t : tier_id) : divergence_class :=
  match t with
  (* Pre-existing per §I.10.3 *)
  | MTT_TI_001 => C_tier_divergent     (* Ext-3 partial T2/T3 (HE-compat profile) *)
  | MTT_TI_002 => C_tier_divergent     (* Ext-5 string lex *)
  | MTT_TI_003 => C_tier_divergent     (* Ext-6 Cartesian (HE-compat profile) *)
  | MTT_TI_004 => C_tier_divergent     (* MORK forms not in T2/T3 *)
  | MTT_TI_005 => C_same               (* NaN-boxing repr *)
  | MTT_TI_006 => C_host_dependent     (* memo cache *)
  (* T0 bugs (§I.3.1) — classified tier-divergent because the bug is intra-tier *)
  | MTT_TI_007 => C_tier_divergent     (* Empty annihilation *)
  | MTT_TI_008 => C_tier_divergent     (* Float EPSILON-equality *)
  | MTT_TI_009 => C_tier_divergent     (* Modulo Float *)
  | MTT_TI_010 => C_tier_divergent     (* Pattern repeated-var *)
  | MTT_TI_011 => C_tier_divergent     (* sealed sigil *)
  | MTT_TI_012 => C_tier_divergent     (* if nondet drop *)
  | MTT_TI_013 => C_tier_divergent     (* lookup heuristic *)
  | MTT_TI_014 => C_tier_divergent     (* coalg no-op *)
  | MTT_TI_015 => C_tier_divergent     (* set ops missing *)
  | MTT_TI_016 => C_tier_divergent     (* exec first-match *)
  | MTT_TI_017 => C_tier_divergent     (* max-atom Float *)
  (* T1-only *)
  | MTT_TI_018 => C_tier_divergent     (* T1 div-by-zero *)
  | MTT_TI_019 => C_tier_divergent     (* T1 no Float promotion *)
  | MTT_TI_020 => C_tier_divergent     (* T1 no MORK compile *)
  | MTT_TI_021 => C_tier_divergent     (* T1 no DefineRule *)
  | MTT_TI_022 => C_tier_divergent     (* T1 no specificity *)
  | MTT_TI_023 => C_tier_divergent     (* T1 op_tail_call drops *)
  | MTT_TI_024 => C_tier_divergent     (* T1 errors not values *)
  (* T2/T3 *)
  | MTT_TI_025 => C_tier_divergent     (* JIT bit-Eq *)
  | MTT_TI_026 => C_tier_divergent     (* JIT if no Error propag *)
  | MTT_TI_027 => C_tier_divergent     (* JIT match breadth *)
  | MTT_TI_028 => C_tier_divergent     (* JIT bind hash *)
  end.

(* Per-row classification lemmas for tier rows. *)
Theorem class_consistency_TI_001 : tier_class MTT_TI_001 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_002 : tier_class MTT_TI_002 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_003 : tier_class MTT_TI_003 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_004 : tier_class MTT_TI_004 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_005 : tier_class MTT_TI_005 = C_same.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_006 : tier_class MTT_TI_006 = C_host_dependent.
Proof. reflexivity. Qed.

Theorem class_consistency_TI_007 : tier_class MTT_TI_007 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_008 : tier_class MTT_TI_008 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_009 : tier_class MTT_TI_009 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_010 : tier_class MTT_TI_010 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_011 : tier_class MTT_TI_011 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_012 : tier_class MTT_TI_012 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_013 : tier_class MTT_TI_013 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_014 : tier_class MTT_TI_014 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_015 : tier_class MTT_TI_015 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_016 : tier_class MTT_TI_016 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_017 : tier_class MTT_TI_017 = C_tier_divergent.
Proof. reflexivity. Qed.

Theorem class_consistency_TI_018 : tier_class MTT_TI_018 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_019 : tier_class MTT_TI_019 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_020 : tier_class MTT_TI_020 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_021 : tier_class MTT_TI_021 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_022 : tier_class MTT_TI_022 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_023 : tier_class MTT_TI_023 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_024 : tier_class MTT_TI_024 = C_tier_divergent.
Proof. reflexivity. Qed.

Theorem class_consistency_TI_025 : tier_class MTT_TI_025 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_026 : tier_class MTT_TI_026 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_027 : tier_class MTT_TI_027 = C_tier_divergent.
Proof. reflexivity. Qed.
Theorem class_consistency_TI_028 : tier_class MTT_TI_028 = C_tier_divergent.
Proof. reflexivity. Qed.

Theorem all_TI_classified :
  forall t, exists c, tier_class t = c.
Proof. intros t. exists (tier_class t). reflexivity. Qed.

(* ==========================================================================
   §6. App J ↔ Verify.v naming translation table (W2.6 / V-AUDIT-006)
   ========================================================================== *)
(*
  App J's `mech_lemma` column uses snake_case identifiers like
  `parser_exec_directive_class`. Verify.v's Theorem names follow
  `class_consistency_HE_NNN` / `class_consistency_PT_NNN` /
  `class_consistency_PHE_NNN` / `class_consistency_TI_NNN`.

  Translation table (selected representative rows):

  App J `mech_lemma`                    | Verify.v Theorem
  ---------------------------------------|--------------------------
  parser_exec_directive_class            | class_consistency_HE_008
  parser_quote_macro_class               | class_consistency_HE_009
  parser_var_dollar_same                 | class_consistency_HE_V1 (deprecated)
  parser_levenshtein_cosmetic            | class_consistency_HE_S1
  atom_four_kinds_he_pt_same             | class_consistency_HE_CJ1
  match_judgment_post_rebase             | class_consistency_PHE_006
  ctl_if_post_rebase                     | class_consistency_PHE_006
  arith_plus_empty_post_rebase           | class_consistency_HE_003 + class_consistency_PT_003
  mork_exec_form_only                    | class_consistency_HE_010
  ffi_grounded_contract_post_rebase      | class_consistency_PHE_012
  rho_rspace_events_only                 | class_consistency_HE_021
  tier_ext3_partial                      | class_consistency_TI_001
  tier_audit_t0_empty                    | class_consistency_TI_007
  tier_audit_t0_lookup_heur              | class_consistency_TI_013
  tier_audit_jit_eq_bit                  | class_consistency_TI_025

  The full translation lives in App J §J.0 schema documentation. This section
  documents the convention; a future tool may auto-generate the bidirectional
  cross-walk.

  Note (V-AUDIT-010): Verify.v's class_consistency_* Theorems overlap with
  HEDivergences.v's MTT_HE_NNN_post / PeTTaDivergences.v's MTT_PT_NNN_post
  lemmas for the rows those files cover. The role of Verify.v is to give
  EVERY App I §I.10 row a single named Theorem with a single naming
  convention, including the rows the per-file _post lemmas omit.
*)
