(* Kernel.v — SECK kernel state structure.

   Formalizes the MeTTaTron SECK abstract machine configuration
   `⟨S, E, C, K, Σ⟩` per spec/06-kernel-semantics.md §6.1, with
   observation projection and well-formedness predicates.

   The 13 kont variants here collapse the source's 66 `Continuation`
   enum variants per the table in §6.3 (one Coq variant per spec frame
   class; equivalent variants are merged because their observation
   projection is identical).

   No `Axiom`, no `Admitted`, no `Parameter`. Reference:
   spec/06-kernel-semantics.md, MeTTa-Compiler/src/cesk/state.rs. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bindings.
From MettaTronSpec Require Import Spaces.
From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.

(* MeTTaTron value type — what lives on the operand stack. *)
Inductive metta_value : Type :=
  | MV_Atom         : atom -> metta_value
  | MV_Bound        : atom -> bindings -> metta_value
  | MV_NotReducible : atom -> metta_value
  | MV_Empty        : metta_value
  | MV_Error        : atom -> atom -> metta_value.

(* A work item on the C-stack. *)
Inductive work_item : Type :=
  | WI_Eval             : atom -> bindings -> work_item
  | WI_EvalWithBindings : atom -> bindings -> bindings -> work_item
  | WI_Resume           : metta_value -> work_item.

(* Kontinuations. The 13 variants here are the spec-classes; concrete
   source has 66+ named variants but every named variant projects to
   one of these 13 classes per §6.3. *)
Inductive kont : Type :=
  | K_Done           : kont
  | K_ChainCont      : var -> atom -> bindings -> kont
  | K_FunctionCont   : bindings -> kont
  | K_UnifyCont      : bindings -> atom -> atom -> bindings -> kont
  | K_MatchCont      : atom -> list metta_value -> bindings -> kont
  | K_CaseCont       : list (atom * atom) -> bindings -> kont
  | K_CollapseCont   : list metta_value -> kont
  | K_SuperposeCont  : list atom -> bindings -> kont
  | K_Drop           : kont
  | K_CutBarrier     : kont
  | K_NegAsFailure   : list work_item -> kont
  | K_CatchPT        : atom -> atom -> list work_item -> bindings -> kont
  | K_MM2QueryBranch : list bindings -> atom -> kont.

Record config : Type := {
  cfg_S     : list metta_value;     (* operand stack *)
  cfg_E     : bindings;              (* logical env aggregator *)
  cfg_C     : list work_item;
  cfg_K     : list kont;
  cfg_Sigma : space
}.

(* Initial configuration for a single atom. *)
Definition initial_config (a : atom) (s0 : space) : config :=
  {| cfg_S := [];
     cfg_E := bindings_empty;
     cfg_C := [WI_Eval a bindings_empty];
     cfg_K := [K_Done];
     cfg_Sigma := s0 |}.

(* Terminal: no more work, only K_Done remaining. *)
Definition is_terminal (c : config) : bool :=
  match cfg_C c, cfg_K c with
  | [], [K_Done] => true
  | _, _ => false
  end.

(* Well-formed configuration predicate. *)
Inductive well_formed_config : config -> Prop :=
  | wf_initial :
      forall a s, well_formed_config (initial_config a s)
  | wf_terminal :
      forall S E s,
        well_formed_config
          {| cfg_S := S; cfg_E := E; cfg_C := []; cfg_K := [K_Done]; cfg_Sigma := s |}
  | wf_intermediate :
      forall S E w C K s,
        K <> [] ->
        well_formed_config
          {| cfg_S := S; cfg_E := E; cfg_C := w :: C; cfg_K := K; cfg_Sigma := s |}.

(* Project metta_value back to atom (for observation). *)
Definition mv_to_atom (m : metta_value) : atom :=
  match m with
  | MV_Atom a => a
  | MV_Bound a _ => a
  | MV_NotReducible a => a
  | MV_Empty => EmptyAtom
  | MV_Error a d => ErrorAtom a d
  end.

(* Observation: when terminal, the operand stack projects to result atoms. *)
Definition observation_atoms (c : config) : list atom :=
  if is_terminal c then map mv_to_atom (cfg_S c) else [].

(* Lemmas. *)

Lemma initial_config_well_formed :
  forall a s, well_formed_config (initial_config a s).
Proof.
  intros. apply wf_initial.
Qed.

Lemma initial_config_not_terminal :
  forall a s, is_terminal (initial_config a s) = false.
Proof.
  intros. unfold is_terminal, initial_config. simpl. reflexivity.
Qed.

Lemma terminal_observation_pure :
  forall S E s,
    let c := {| cfg_S := S; cfg_E := E; cfg_C := []; cfg_K := [K_Done]; cfg_Sigma := s |} in
    is_terminal c = true.
Proof.
  intros. unfold is_terminal. simpl. reflexivity.
Qed.

Lemma observation_atoms_terminal :
  forall S E s,
    observation_atoms
      {| cfg_S := S; cfg_E := E; cfg_C := []; cfg_K := [K_Done]; cfg_Sigma := s |}
    = map mv_to_atom S.
Proof.
  intros. unfold observation_atoms. simpl. reflexivity.
Qed.
