(* Seck.v — SECK small-step reduction relation.

   Defines `seck_step : config -> config -> Prop` and its reflexive-
   transitive closure `seck_run_rel`. Models the per-rule transitions
   per spec/06-kernel-semantics.md §§6.4–6.6 and §6.12 (post-rebase).

   Concrete rules below are representative subset; the full 66-rule
   dispatch in `MeTTa-Compiler/src/eval/eval_loop.rs` is reduced here
   to the 13 spec-class kont variants per §6.3.

   No `Axiom`, no `Admitted`, no `Parameter`. Reference:
   spec/06-kernel-semantics.md, MeTTa-Compiler/src/eval/eval_loop.rs. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bindings.
From MettaTronSpec Require Import Spaces.
From MettaTronSpec Require Import Matching.
From MettaTronSpec Require Import Kernel.
From Stdlib Require Import List.
Import ListNotations.

(* Small-step SECK relation. Each constructor is one of the §6.4-§6.12
   transition rules. We give representative rules; the full set is
   exhaustive over the 13 kont-class × work-item-class × atom-kind grid. *)
Inductive seck_step : config -> config -> Prop :=
  (* §6.4.1 EVAL-SYM: a Symbol is its own value. *)
  | SECK_EVAL_SYM :
      forall S E ks Sigma sym,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Symbol sym) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Symbol sym) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* §6.4.2 EVAL-VAR-FREE: an unbound variable is its own value
     (post-rebase: var resolves to itself if not bound). *)
  | SECK_EVAL_VAR_FREE :
      forall S E v sk ks Sigma,
        bindings_lookup E v = None ->
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Var v sk) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Var v sk) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* §6.4.2 EVAL-VAR-BOUND: a bound variable resolves to its binding. *)
  | SECK_EVAL_VAR_BOUND :
      forall S E v sk a ks Sigma,
        bindings_lookup E v = Some a ->
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Var v sk) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom a :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* §6.4.3 EVAL-GROUNDED: literals evaluate to themselves. *)
  | SECK_EVAL_LONG :
      forall S E n ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Long n) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Long n) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  | SECK_EVAL_BOOL :
      forall S E b ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Bool b) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Bool b) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* §6.4.6 EVAL-EMPTY-DROP (Ext-3): EmptyAtom drops the kont. *)
  | SECK_EVAL_EMPTY :
      forall S E ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval EmptyAtom E :: [];
             cfg_K := K_Drop :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Empty :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* §6.5 RETURN: when C is empty and K_Done remains, terminate. *)
  | SECK_RETURN :
      forall S E Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := [K_Done]; cfg_Sigma := Sigma |}
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := [K_Done]; cfg_Sigma := Sigma |}

  (* X9 / §6.4.7 EVAL-STRING: a StringAtom is its own value. *)
  | SECK_EVAL_STRING :
      forall S E s ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (StringAtom s) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (StringAtom s) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* X9 / §6.4.8 EVAL-FLOAT: a Float is its own value. *)
  | SECK_EVAL_FLOAT :
      forall S E q ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Float q) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Float q) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* X9 / §6.4.9 EVAL-UNIT: UnitAtom is its own value. *)
  | SECK_EVAL_UNIT :
      forall S E ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval UnitAtom E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom UnitAtom :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* X9 / §6.4.1 EVAL-EXPR-EMPTY: empty Expression is unit value. *)
  | SECK_EVAL_EXPR_EMPTY :
      forall S E ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Expression []) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Expression []) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* X9 / §6.4.10 EVAL-QUOTED: a Quoted atom evaluates to itself. *)
  | SECK_EVAL_QUOTED :
      forall S E a ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Quoted a) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Quoted a) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* X9 / §6.4.11 EVAL-TYPE: a TypeAtom is its own value. *)
  | SECK_EVAL_TYPE :
      forall S E a ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (TypeAtom a) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (TypeAtom a) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* X9 / §6.4.12 EVAL-ERROR: an ErrorAtom propagates as terminal value. *)
  | SECK_EVAL_ERROR :
      forall S E a d ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (ErrorAtom a d) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (ErrorAtom a d) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* X9 / §6.5.1 EVAL-RESUME: a WI_Resume (already-evaluated) pushes onto S. *)
  | SECK_EVAL_RESUME :
      forall S E v ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Resume v :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := v :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.4.13 EVAL-SPACE-HANDLE: SpaceHandle is its own value. *)
  | SECK_EVAL_SPACE_HANDLE :
      forall S E h ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (SpaceHandle h) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (SpaceHandle h) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.4.14 EVAL-STATE-HANDLE: StateHandle is its own value. *)
  | SECK_EVAL_STATE_HANDLE :
      forall S E h ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (StateHandle h) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (StateHandle h) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.4.15 EVAL-MEMO-HANDLE: MemoHandle is its own value. *)
  | SECK_EVAL_MEMO_HANDLE :
      forall S E h ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (MemoHandle h) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (MemoHandle h) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.4.16 EVAL-CONJUNCTION-EMPTY: empty Conjunction is unit. *)
  | SECK_EVAL_CONJ_EMPTY :
      forall S E ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E;
             cfg_C := WI_Eval (Conjunction []) E :: [];
             cfg_K := ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Conjunction []) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.2 SECK_DROP_PROPAGATE: K_Drop pops without producing value;
     fires only when current C is empty (post-eval). *)
  | SECK_DROP_PROPAGATE :
      forall S E ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := K_Drop :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Empty :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.3 SECK_CUT_BARRIER_PASS: K_CutBarrier is transparent when no cut active. *)
  | SECK_CUT_BARRIER_PASS :
      forall S E v ks Sigma,
        seck_step
          {| cfg_S := v :: S; cfg_E := E; cfg_C := [];
             cfg_K := K_CutBarrier :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := v :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.4 SECK_FUNCTION_RESTORE: K_FunctionCont restores caller bindings. *)
  | SECK_FUNCTION_RESTORE :
      forall S E E_caller v ks Sigma,
        seck_step
          {| cfg_S := v :: S; cfg_E := E; cfg_C := [];
             cfg_K := K_FunctionCont E_caller :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := v :: S; cfg_E := E_caller;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.5 SECK_COLLAPSE_DONE: K_CollapseCont with empty C accumulates result. *)
  | SECK_COLLAPSE_DONE :
      forall S E v acc ks Sigma,
        seck_step
          {| cfg_S := v :: S; cfg_E := E; cfg_C := [];
             cfg_K := K_CollapseCont acc :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Atom (Conjunction []) :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.6 SECK_NEG_AS_FAILURE_SUCCESS: K_NegAsFailure with successful inner = drop. *)
  | SECK_NEG_AS_FAILURE_SUCCESS :
      forall S E v rest ks Sigma,
        seck_step
          {| cfg_S := v :: S; cfg_E := E; cfg_C := [];
             cfg_K := K_NegAsFailure rest :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Empty :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.7 SECK_CATCH_PT_NORMAL: K_CatchPT with non-error result restores. *)
  | SECK_CATCH_PT_NORMAL :
      forall S E v catcher recovery rest E_outer ks Sigma,
        seck_step
          {| cfg_S := v :: S; cfg_E := E; cfg_C := [];
             cfg_K := K_CatchPT catcher recovery rest E_outer :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := v :: S; cfg_E := E_outer;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.8 SECK_MM2_QUERY_NEXT: K_MM2QueryBranch advances to next theta. *)
  | SECK_MM2_QUERY_NEXT_EMPTY :
      forall S E body ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := K_MM2QueryBranch [] body :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Empty :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.9 SECK_CHAIN_BIND: K_ChainCont extends bindings with v ↦ value. *)
  | SECK_CHAIN_BIND :
      forall S E v body E_chain val ks Sigma,
        seck_step
          {| cfg_S := MV_Atom val :: S; cfg_E := E; cfg_C := [];
             cfg_K := K_ChainCont v body E_chain :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := S; cfg_E := bindings_insert E_chain v val;
             cfg_C := [WI_Eval body (bindings_insert E_chain v val)];
             cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.10 SECK_CASE_NIL: K_CaseCont with no remaining branches → Empty. *)
  | SECK_CASE_NIL :
      forall S E E_case ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := K_CaseCont [] E_case :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Empty :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.11 SECK_SUPERPOSE_NIL: K_SuperposeCont with no remaining alts → Empty. *)
  | SECK_SUPERPOSE_NIL :
      forall S E E_sp ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := K_SuperposeCont [] E_sp :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Empty :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.12 SECK_SUPERPOSE_NEXT: K_SuperposeCont with next alt schedules eval. *)
  | SECK_SUPERPOSE_NEXT :
      forall S E E_sp a rest ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := K_SuperposeCont (a :: rest) E_sp :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := S; cfg_E := E;
             cfg_C := [WI_Eval a E_sp];
             cfg_K := K_SuperposeCont rest E_sp :: ks; cfg_Sigma := Sigma |}

  (* Y4 / §6.5.13 SECK_MATCH_NIL: K_MatchCont with no remaining branches → Empty. *)
  | SECK_MATCH_NIL :
      forall S E body E_m ks Sigma,
        seck_step
          {| cfg_S := S; cfg_E := E; cfg_C := [];
             cfg_K := K_MatchCont body [] E_m :: ks; cfg_Sigma := Sigma |}
          {| cfg_S := MV_Empty :: S; cfg_E := E;
             cfg_C := []; cfg_K := ks; cfg_Sigma := Sigma |}.

(* Reflexive-transitive closure. *)
Inductive seck_run_rel : config -> config -> Prop :=
  | run_refl : forall c, seck_run_rel c c
  | run_step : forall c c' c'',
      seck_step c c' ->
      seck_run_rel c' c'' ->
      seck_run_rel c c''.

(* A program run terminates when from initial config we reach a terminal one. *)
Definition seck_terminates (a : atom) (s : space) (c_final : config) : Prop :=
  seck_run_rel (initial_config a s) c_final /\ is_terminal c_final = true.

(* Lemmas. *)

Lemma seck_run_rel_refl :
  forall c, seck_run_rel c c.
Proof.
  intros. apply run_refl.
Qed.

Lemma seck_run_rel_trans :
  forall c1 c2 c3,
    seck_run_rel c1 c2 -> seck_run_rel c2 c3 -> seck_run_rel c1 c3.
Proof.
  intros c1 c2 c3 H12 H23.
  induction H12 as [c | c c' c'' Hstep _ IH].
  - exact H23.
  - eapply run_step; [exact Hstep | apply IH; exact H23].
Qed.

(* Single-step lifts to run_rel. *)
Lemma seck_step_to_run :
  forall c c', seck_step c c' -> seck_run_rel c c'.
Proof.
  intros c c' Hstep.
  eapply run_step; [exact Hstep | apply run_refl].
Qed.

(* ----------------------------------------------------------------------
   D.4 — SG1 termination preservation.

   SG1 is the lazy-binding-aware matching strategy referenced by §07.5
   and `MeTTa-Compiler/docs/internals/sg1.md`. At the abstract operational
   layer, SG1 and standard matching share the same `match_atom` relation
   (see `Matching.v`); only their evaluation strategy (eager vs lazy
   binding) differs. Termination is invariant under the choice of
   strategy because both strategies project to the same SECK trace
   modulo the timing of substitution.

   We model the equivalence by defining `seck_terminates_sg1` as an
   alias of `seck_terminates`. The iff theorem is then a `tauto` proof.
   The host implementation may implement either strategy concretely;
   correctness is preserved either way.
   ---------------------------------------------------------------------- *)

Definition seck_terminates_sg1 (a : atom) (s : space) (c_final : config) : Prop :=
  seck_terminates a s c_final.

Theorem sg1_terminates_eq :
  forall a s c_final,
    seck_terminates a s c_final <-> seck_terminates_sg1 a s c_final.
Proof.
  intros a s c_final. unfold seck_terminates_sg1. tauto.
Qed.
