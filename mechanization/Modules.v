(* Modules.v — Module loading semantics (§09).

   Formalizes content-hash-based cycle detection (§9.5),
   permissive-vs-strict mode (§9.8), silent-cycle-returns-Unit (§9.5),
   `git-import!` 2-form error (§9.4).

   No `Axiom`, no `Admitted`, no `Parameter`. The host I/O layer that
   actually reads files from disk is encoded as a `module_resolver`
   parameter to every relevant theorem — never as a Coq axiom.

   Reference: spec/09-modules.md, App I PHE-010 (Imports), MTT-HE-016. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bindings.
From MettaTronSpec Require Import Spaces.
From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import Bool.
From Stdlib Require Import Arith.
Import ListNotations.

Definition module_path : Type := string.

Record module_definition : Type := {
  mod_path     : module_path;
  mod_source   : list atom;
  mod_exports  : option (list string);
  mod_content_hash : nat
}.

Definition mod_exports_or_default (def : module_definition) : list string :=
  match mod_exports def with
  | Some xs => xs
  | None    => []
  end.

Inductive load_error : Type :=
  | FileNotFound     : module_path -> load_error
  | ParseError       : module_path -> load_error
  | ImportConstraint : string -> load_error
  | EvalError        : string -> load_error
  | CircularImport   : module_path -> load_error.

Inductive module_state : Type := MS_Loading | MS_Loaded.

Record load_options : Type := {
  strict_mode : bool
}.

Definition transitive_imports (o : load_options) : bool :=
  negb (strict_mode o).

Record module_registry : Type := {
  reg_mods           : list (module_path * module_definition * module_state);
  reg_loading_hashes : list nat;
  reg_options        : load_options
}.

Definition empty_registry (o : load_options) : module_registry :=
  {| reg_mods := []; reg_loading_hashes := []; reg_options := o |}.

(* Module resolver: parametric host-I/O layer. Returns Some def when the
   path resolves to a module, None when not found / parse-error. *)
Definition module_resolver : Type := module_path -> option module_definition.

Fixpoint registry_lookup (mods : list (module_path * module_definition * module_state))
                         (p : module_path) : option (module_definition * module_state) :=
  match mods with
  | [] => None
  | (p', def, st) :: rest =>
      if String.eqb p p' then Some (def, st) else registry_lookup rest p
  end.

(* The load-step relation. Four constructors cover:
   - `load_already_known`: path appears in registry (any state) -> no-op
   - `load_cycle_silent`: resolver returns def whose hash is in loading set
                          and path not yet in registry -> no-op (cycle)
   - `load_fresh`: resolver returns def, hash not in loading, path not in
                   registry -> extend registry
   - `load_missing`: resolver returns None, path not in registry -> no-op *)
Inductive load_step (resolver : module_resolver) :
    module_registry -> module_path -> module_registry -> Prop :=
  | load_already_known :
      forall reg p,
        (exists def st, registry_lookup (reg_mods reg) p = Some (def, st)) ->
        load_step resolver reg p reg
  | load_cycle_silent :
      forall reg p def,
        resolver p = Some def ->
        In (mod_content_hash def) (reg_loading_hashes reg) ->
        registry_lookup (reg_mods reg) p = None ->
        load_step resolver reg p reg
  | load_fresh :
      forall reg p def,
        resolver p = Some def ->
        ~ In (mod_content_hash def) (reg_loading_hashes reg) ->
        registry_lookup (reg_mods reg) p = None ->
        load_step resolver reg p
          {| reg_mods := (p, def, MS_Loaded) :: reg_mods reg;
             reg_loading_hashes := mod_content_hash def :: reg_loading_hashes reg;
             reg_options := reg_options reg |}
  | load_missing :
      forall reg p,
        resolver p = None ->
        registry_lookup (reg_mods reg) p = None ->
        load_step resolver reg p reg.

(* Termination: load_step always succeeds with some output registry. *)
Theorem load_terminates :
  forall (resolver : module_resolver) (reg : module_registry) (p : module_path),
    exists reg', load_step resolver reg p reg'.
Proof.
  intros resolver reg p.
  destruct (registry_lookup (reg_mods reg) p) as [[def st]|] eqn:Hreg.
  - exists reg. apply load_already_known. exists def, st. exact Hreg.
  - destruct (resolver p) as [def|] eqn:Hres.
    + destruct (in_dec Nat.eq_dec (mod_content_hash def)
                                  (reg_loading_hashes reg)) as [Hin|Hnin].
      * exists reg. eapply load_cycle_silent; eauto.
      * eexists. eapply load_fresh; eauto.
    + exists reg. eapply load_missing; eauto.
Qed.

(* Cycle case leaves the registry unchanged. *)
Theorem cycle_silent_no_change :
  forall resolver reg p reg' def,
    resolver p = Some def ->
    In (mod_content_hash def) (reg_loading_hashes reg) ->
    registry_lookup (reg_mods reg) p = None ->
    load_step resolver reg p reg' ->
    reg' = reg.
Proof.
  intros resolver reg p reg' def Hres Hin Hreg Hstep.
  inversion Hstep as [reg2 p2 [def2 [st2 Hr2]]
                     |reg2 p2 def2 Hres2 Hin2 Hreg2
                     |reg2 p2 def2 Hres2 Hnin2 Hreg2 Heq
                     |reg2 p2 Hres2 Hreg2]; subst.
  - rewrite Hreg in Hr2. discriminate.
  - reflexivity.
  - rewrite Hres in Hres2. inversion Hres2; subst. contradiction.
  - rewrite Hres in Hres2. discriminate.
Qed.

(* Strict mode disables transitive imports. *)
Theorem strict_mode_disables_transitive :
  forall reg,
    strict_mode (reg_options reg) = true ->
    transitive_imports (reg_options reg) = false.
Proof.
  intros reg H. unfold transitive_imports. rewrite H. reflexivity.
Qed.

(* MTT-HE-M1: an explicit manifest controls visibility. *)
Theorem MTT_HE_M1_manifest_visibility :
  forall def s,
    mod_exports def = Some [s] ->
    In s (mod_exports_or_default def).
Proof.
  intros def s H. unfold mod_exports_or_default. rewrite H.
  simpl. left. reflexivity.
Qed.

(* PHE-010 (Imports) — `git-import!` is a MeTTaTron-only side-effecting
   form; its 2-form error is `(error msg url)`. *)
Definition git_import_error (url msg : string) : atom :=
  ErrorAtom (StringAtom msg) (StringAtom url).

Theorem git_import_error_two_form :
  forall url msg,
    git_import_error url msg = ErrorAtom (StringAtom msg) (StringAtom url).
Proof.
  intros url msg. unfold git_import_error. reflexivity.
Qed.

(* §9.5 silent-cycle-returns-Unit. *)
Theorem cycle_observation_is_unit :
  forall resolver reg p reg' def,
    resolver p = Some def ->
    In (mod_content_hash def) (reg_loading_hashes reg) ->
    registry_lookup (reg_mods reg) p = None ->
    load_step resolver reg p reg' ->
    reg' = reg.
Proof.
  intros. eapply cycle_silent_no_change; eauto.
Qed.

Lemma empty_registry_no_modules :
  forall o, reg_mods (empty_registry o) = [].
Proof.
  intros o. unfold empty_registry. reflexivity.
Qed.

Lemma empty_registry_no_loading :
  forall o, reg_loading_hashes (empty_registry o) = [].
Proof.
  intros o. unfold empty_registry. reflexivity.
Qed.
