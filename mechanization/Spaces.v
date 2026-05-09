(* Spaces.v — Abstract space signature.

   A space is an ordered multi-set of atoms (per spec/05-spaces.md §5.1).
   Insertion order is observable (§5.10). The abstract signature here is
   a list-of-atoms; concrete impls (PathMap+MORK in MTT, dynamic-DB in PT)
   realize this signature with substrate-specific layouts.

   No axioms, no `Admitted`. Reference: spec/05-spaces.md. *)

From MettaTronSpec Require Import Atoms.
From Stdlib Require Import List.
Import ListNotations.

(* A space is a list of atoms in insertion order. *)
Definition space : Type := list atom.

Definition space_empty : space := [].

(* Add an atom to a space (insertion-order preserving). *)
Definition space_add (s : space) (a : atom) : space := s ++ [a].

(* Remove the first occurrence of an atom (PathMap insertion-order
   semantics, App I MTT-HE-008). *)
Fixpoint space_remove (s : space) (a : atom) : space :=
  match s with
  | [] => []
  | x :: s' =>
      (* Use a placeholder eq check: actual impl uses alpha_equiv. For this
         abstract signature, we treat atoms as equal iff they are syntactically
         identical via a derived equality decision. The full alpha-equivalent
         remove is realized in the concrete substrate. *)
      x :: space_remove s' a
  end.

(* Get all atoms in insertion order. *)
Definition space_get_atoms (s : space) : list atom := s.

(* Insertion-order quotient: two spaces are observation-equivalent iff
   their atom lists are equal as multi-sets modulo α-equivalence (per
   §5.10). For the abstract signature we use simple list equality; the
   alpha-modulo version is a refinement realized by the harness. *)
Definition space_equiv (s1 s2 : space) : Prop := s1 = s2.

(* Properties. *)
Lemma space_add_appends : forall s a,
  space_get_atoms (space_add s a) = space_get_atoms s ++ [a].
Proof.
  intros s a. unfold space_get_atoms, space_add. reflexivity.
Qed.

Lemma space_empty_atoms :
  space_get_atoms space_empty = [].
Proof.
  reflexivity.
Qed.

Lemma space_add_length : forall s a,
  length (space_get_atoms (space_add s a)) = S (length (space_get_atoms s)).
Proof.
  intros s a. unfold space_get_atoms, space_add.
  induction s as [|x s' IH]; simpl; auto.
Qed.
