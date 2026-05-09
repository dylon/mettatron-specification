(* Bindings.v — Bindings + BindingsSet merge.

   A `bindings` is a partial map from variable to atom. A `BindingsSet` is
   a multi-set of `bindings` (per spec §04.5.3, multiplicity is observable
   through `collapse-bind`).

   This file defines the canonical Bindings record, the merge operator
   `bindings_merge` (substitution composition), and the BindingsSet type.
   It does NOT commit to a concrete implementation strategy (substitution
   list vs union-find); both are observation-equivalent per BISIM-MINI.

   No axioms, no `Admitted`. Reference: spec/04-matching.md §4.4-§4.5.3. *)

From MettaTronSpec Require Import Atoms.
From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import Bool.
From Stdlib Require Import Arith.
Import ListNotations.

(* A binding is a (variable, atom) pair. *)
Definition binding : Type := var * atom.

(* A bindings set is a list of bindings (treated as a partial map; first
   match wins for lookup). *)
Definition bindings : Type := list binding.

(* Empty bindings. *)
Definition bindings_empty : bindings := [].

(* Lookup a variable in bindings; returns None if not bound. *)
Fixpoint bindings_lookup (b : bindings) (v : var) : option atom :=
  match b with
  | [] => None
  | (v', a) :: b' =>
      if String.eqb (var_name v) (var_name v') &&
         Nat.eqb (var_id v) (var_id v')
      then Some a
      else bindings_lookup b' v
  end.

(* Insert a (var, atom) pair, shadowing any prior binding. *)
Definition bindings_insert (b : bindings) (v : var) (a : atom) : bindings :=
  (v, a) :: b.

(* Merge two bindings: extend `b1` with each binding from `b2` that is
   compatible. Compatible = either var is unbound in b1, or its existing
   value α-equivalent to the new value. Returns None on conflict. *)
Fixpoint bindings_merge_rec (b1 : bindings) (b2 : bindings) : option bindings :=
  match b2 with
  | [] => Some b1
  | (v, a) :: b2' =>
      match bindings_lookup b1 v with
      | None => bindings_merge_rec ((v, a) :: b1) b2'
      | Some a' =>
          if (* α-equivalence is decidable for many cases but not full *)
             match a, a' with
             | Symbol s1, Symbol s2 => String.eqb s1 s2
             | _, _ => false   (* conservative: only Symbol-Symbol decidable here *)
             end
          then bindings_merge_rec b1 b2'
          else None
      end
  end.

Definition bindings_merge (b1 b2 : bindings) : option bindings :=
  bindings_merge_rec b1 b2.

(* BindingsSet — multi-set of bindings. *)
Definition BindingsSet : Type := list bindings.

Definition BindingsSet_empty : BindingsSet := [].

Definition BindingsSet_singleton (b : bindings) : BindingsSet := [b].

(* Cartesian merge: merge each pair from b1 × b2 that is compatible. *)
Definition BindingsSet_merge (s1 s2 : BindingsSet) : BindingsSet :=
  List.flat_map (fun b1 =>
    List.fold_right (fun b2 acc =>
      match bindings_merge b1 b2 with
      | Some b => b :: acc
      | None => acc
      end) [] s2) s1.

(* Properties — small lemmas usable by downstream proofs. *)

Lemma bindings_lookup_empty :
  forall v, bindings_lookup bindings_empty v = None.
Proof.
  intros v. simpl. reflexivity.
Qed.

Lemma bindings_insert_lookup_same :
  forall b v a,
    bindings_lookup (bindings_insert b v a) v = Some a.
Proof.
  intros b v a. simpl.
  rewrite String.eqb_refl. rewrite Nat.eqb_refl.
  reflexivity.
Qed.

Lemma bindings_merge_empty_right :
  forall b, bindings_merge b bindings_empty = Some b.
Proof.
  intros b. unfold bindings_merge. simpl. reflexivity.
Qed.

Lemma BindingsSet_merge_empty_left :
  forall s, BindingsSet_merge BindingsSet_empty s = BindingsSet_empty.
Proof.
  intros s. unfold BindingsSet_merge. simpl. reflexivity.
Qed.

Lemma BindingsSet_merge_empty_right :
  forall s, BindingsSet_merge s BindingsSet_empty = BindingsSet_empty.
Proof.
  intros s. unfold BindingsSet_merge.
  induction s as [|b s' IH]; simpl; auto.
Qed.
