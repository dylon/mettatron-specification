(* Interpreter.v — MeTTaTron's interpreter as evaluation function.

   Wraps `seck_run` as a top-level evaluator over a directive list,
   distinguishing `add-atom` directives from `!`-evaluation directives
   per spec/11-runner.md.

   No `Axiom`, no `Admitted`, no `Parameter`. Reference:
   spec/11-runner.md, spec/06-kernel-semantics.md. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bindings.
From MettaTronSpec Require Import Spaces.
From MettaTronSpec Require Import Bisimilarity.
From MettaTronSpec Require Import Kernel.
From MettaTronSpec Require Import Seck.
From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.
Open Scope string_scope.

(* A directive is one of: add the atom to the space, or evaluate it. *)
Inductive directive : Type :=
  | DirectAdd  : atom -> directive
  | DirectEval : atom -> directive.

(* Classify by syntactic head: `! a` is evaluation; everything else is
   addition. *)
Definition classify_directive (a : atom) : directive :=
  match a with
  | Expression (Symbol s :: rest) =>
      if String.eqb s "!" then
        match rest with
        | [a'] => DirectEval a'
        | _ => DirectEval (Expression rest)
        end
      else DirectAdd a
  | _ => DirectAdd a
  end.

Close Scope string_scope.

(* Single-step interpretation. *)
Inductive interp_step : space -> list (list metta_value) -> directive ->
                        space -> list (list metta_value) -> Prop :=
  | I_Add :
      forall s rs a, interp_step s rs (DirectAdd a) (space_add s a) rs
  | I_Eval :
      forall s rs a c_final,
        seck_terminates a s c_final ->
        interp_step s rs (DirectEval a) s (rs ++ [cfg_S c_final]).

(* Multi-step interpretation across a program. *)
Inductive interp_run : space -> list (list metta_value) -> list atom ->
                       space -> list (list metta_value) -> Prop :=
  | IR_Done :
      forall s rs, interp_run s rs [] s rs
  | IR_Step :
      forall s rs a P s' rs' s'' rs'',
        interp_step s rs (classify_directive a) s' rs' ->
        interp_run s' rs' P s'' rs'' ->
        interp_run s rs (a :: P) s'' rs''.

(* Top-level interp: from initial space and program, produce an
   observation. *)
Definition interp (P : list atom) (s0 : space)
                  (obs_result : observation) : Prop :=
  exists s_final rs,
    interp_run s0 [] P s_final rs /\
    obs_result = {|
      obs_results := map (map mv_to_atom) rs;
      obs_errors := [];
      obs_side_effects := [];
      obs_terminates := true;
      obs_mork_quotient := [];
      obs_rho_events := []
    |}.

(* Lemmas. *)

(* `add` directives never extend the result list. *)
Lemma interp_step_add_preserves_results :
  forall s rs a s' rs',
    interp_step s rs (DirectAdd a) s' rs' ->
    rs' = rs.
Proof.
  intros s rs a s' rs' Hstep. inversion Hstep; reflexivity.
Qed.

(* `eval` directives append exactly one result list. *)
Lemma interp_step_eval_appends :
  forall s rs a s' rs',
    interp_step s rs (DirectEval a) s' rs' ->
    exists r, rs' = rs ++ [r].
Proof.
  intros s rs a s' rs' Hstep. inversion Hstep; subst.
  eexists. reflexivity.
Qed.

(* Empty program produces empty results. *)
Lemma interp_empty_program :
  forall s0,
    interp [] s0 {|
      obs_results := [];
      obs_errors := [];
      obs_side_effects := [];
      obs_terminates := true;
      obs_mork_quotient := [];
      obs_rho_events := []
    |}.
Proof.
  intros s0. unfold interp. exists s0, [].
  split.
  - apply IR_Done.
  - simpl. reflexivity.
Qed.

(* The classify_directive function is total: for every atom, exactly one
   classification. *)
Lemma classify_total :
  forall a, classify_directive a = DirectAdd a \/
            exists a', classify_directive a = DirectEval a'.
Proof.
  intros a. unfold classify_directive.
  destruct a; try (left; reflexivity).
  destruct l as [|h r]; try (left; reflexivity).
  destruct h; try (left; reflexivity).
  destruct (String.eqb s "!") eqn:Heq.
  - right. destruct r as [|x [|y r']].
    + exists (Expression []). reflexivity.
    + exists x. reflexivity.
    + exists (Expression (x :: y :: r')). reflexivity.
  - left. reflexivity.
Qed.
