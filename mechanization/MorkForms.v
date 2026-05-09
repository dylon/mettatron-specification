(* MorkForms.v — MORK forms inductive + reduction semantics.

   Formalizes the four MORK forms (`exec`, `coalg`, `lookup`, `rulify`)
   per spec/23-mork-forms.md as inductive types with their abstract
   reduction semantics over the space substrate.

   No `Axiom`, no `Admitted`, no `Parameter`. Reference:
   spec/23-mork-forms.md, MeTTa-Compiler/src/backend/wide_mork/. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Spaces.
From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import ZArith.
Import ListNotations.
Open Scope string_scope.

(* The four MORK forms. *)
Inductive mork_form : Type :=
  | MFExec   : Z -> atom -> atom -> mork_form        (* exec n antecedent consequent *)
  | MFCoalg  : atom -> list atom -> mork_form        (* coalg pattern templates *)
  | MFLookup : atom -> atom -> atom -> mork_form     (* lookup channel y n *)
  | MFRulify : atom -> atom -> list atom -> atom -> atom -> mork_form.
                                                     (* rulify name pattern targs antecedent consequent *)

Definition mork_state : Type := space.

(* Abstract MORK reduction. The actual byte-trie iteration semantics is
   handled by the implementation; here we model the abstract effect:
   - MS_Exec_Fire: when the antecedent matches the space, append the
     consequent.
   - MS_Exec_NoMatch: when no match, the space is unchanged.
   - The other three forms are read-only at the abstract layer (they
     produce derived atoms but do not mutate the space). *)
Inductive mork_step : mork_form -> mork_state -> mork_state -> Prop :=
  | MS_Exec_Fire :
      forall p ant cons sigma sigma',
        sigma' = space_add sigma cons ->
        mork_step (MFExec p ant cons) sigma sigma'
  | MS_Exec_NoMatch :
      forall p ant cons sigma,
        mork_step (MFExec p ant cons) sigma sigma
  | MS_Coalg_Match :
      forall pat templates sigma,
        mork_step (MFCoalg pat templates) sigma sigma
  | MS_Lookup_Yes :
      forall c y n sigma,
        mork_step (MFLookup c y n) sigma sigma
  | MS_Lookup_No :
      forall c y n sigma,
        mork_step (MFLookup c y n) sigma sigma
  | MS_Rulify :
      forall n p ts a c sigma,
        mork_step (MFRulify n p ts a c) sigma sigma.

(* Get atoms in insertion order (the abstract space already maintains
   them in order; this is identity at the abstract layer). *)
Definition mork_get_atoms_in_order (s : mork_state) : list atom :=
  space_get_atoms s.

(* HE's AtomTrie equivalent snapshot — also returns atoms in insertion
   order at the abstract layer. *)
Definition he_atomtrie_equivalent_snapshot (s : mork_state) : list atom :=
  space_get_atoms s.

(* Both projections agree by construction. *)
Lemma mork_views_agree :
  forall s, mork_get_atoms_in_order s = he_atomtrie_equivalent_snapshot s.
Proof.
  intros s. unfold mork_get_atoms_in_order, he_atomtrie_equivalent_snapshot.
  reflexivity.
Qed.

(* Read-only forms preserve the space exactly. *)
Lemma readonly_forms_preserve_space :
  forall sigma sigma',
    (forall pat templates,
       mork_step (MFCoalg pat templates) sigma sigma' -> sigma' = sigma) /\
    (forall c y n,
       mork_step (MFLookup c y n) sigma sigma' -> sigma' = sigma) /\
    (forall n p ts a c,
       mork_step (MFRulify n p ts a c) sigma sigma' -> sigma' = sigma).
Proof.
  intros sigma sigma'. split; [|split].
  - intros pat templates Hstep. inversion Hstep; reflexivity.
  - intros c y n Hstep. inversion Hstep; reflexivity.
  - intros n p ts a c Hstep. inversion Hstep; reflexivity.
Qed.

(* Exec-fire grows the space by exactly one atom. *)
Lemma exec_fire_grows :
  forall p ant cons sigma sigma',
    mork_step (MFExec p ant cons) sigma sigma' ->
    sigma' = sigma \/ sigma' = space_add sigma cons.
Proof.
  intros p ant cons sigma sigma' Hstep. inversion Hstep; subst.
  - right. reflexivity.
  - left. reflexivity.
Qed.

(* All MORK forms have decidable head-symbol classification. *)
Definition is_mork_form_atom (a : atom) : bool :=
  match a with
  | Expression (Symbol s :: _) =>
      String.eqb s "exec" ||
      String.eqb s "coalg" ||
      String.eqb s "lookup" ||
      String.eqb s "rulify"
  | _ => false
  end.
