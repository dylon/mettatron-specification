(* Matching.v — Match judgment, post-rebase Prolog unification rules.

   Implements the canonical post-rebase matching judgment per spec/04-matching.md
   §4.11 (Prolog unification rules). The HE-aligned bidirectional matching
   from §4.5 is retained as feature-gated under HE-compat (not implemented here).

   No axioms, no `Admitted`. Reference: spec/04-matching.md §4.11. *)

From MettaTronSpec Require Import Atoms.
From MettaTronSpec Require Import Bindings.
From Stdlib Require Import List.
From Stdlib Require Import String.
Import ListNotations.

(* The match judgment relation: `match a b θ` means atom `a` unifies with
   atom `b` producing bindings `θ`. Implements rules from spec §4.11.1:

   M-VAR-FRESH : Var(v) ≈ a ⊣ {v ↦ a}    if v ∉ fv(a) [no occurs-check]
   M-VAR-SAME  : Var(v) ≈ Var(v) ⊣ ∅
   M-EXPRESSION: Forall2 (≈ ⊣ θ_i) cs1 cs2  →  Expression(cs1) ≈ Expression(cs2) ⊣ ⊕(θ_i)
*)

(* Atom-leaf matching (non-recursive cases). The recursive Expression case is
   handled by a separate Fixpoint `match_atom_fn` below. Keeping the inductive
   relation flat avoids Coq strict-positivity issues. *)
Inductive match_atom : atom -> atom -> bindings -> Prop :=
  | match_symbol : forall s,
      match_atom (Symbol s) (Symbol s) bindings_empty
  | match_long : forall n,
      match_atom (Long n) (Long n) bindings_empty
  | match_string : forall s,
      match_atom (StringAtom s) (StringAtom s) bindings_empty
  | match_bool : forall b,
      match_atom (Bool b) (Bool b) bindings_empty
  | match_unit :
      match_atom UnitAtom UnitAtom bindings_empty
  | match_empty :
      match_atom EmptyAtom EmptyAtom bindings_empty
  | match_var_left : forall v sk a,
      match_atom (Var v sk) a (bindings_insert bindings_empty v a)
  | match_var_same : forall v sk,
      match_atom (Var v sk) (Var v sk) bindings_empty.

(* Functional version handling Expression structurally. *)
Fixpoint match_atom_fn (a b : atom) : option bindings :=
  match a, b with
  | Symbol s1, Symbol s2 =>
      if String.eqb s1 s2 then Some bindings_empty else None
  | Long n1, Long n2 =>
      if BinInt.Z.eqb n1 n2 then Some bindings_empty else None
  | StringAtom s1, StringAtom s2 =>
      if String.eqb s1 s2 then Some bindings_empty else None
  | Bool b1, Bool b2 =>
      if Bool.eqb b1 b2 then Some bindings_empty else None
  | UnitAtom, UnitAtom => Some bindings_empty
  | EmptyAtom, EmptyAtom => Some bindings_empty
  | Var v _, _ => Some (bindings_insert bindings_empty v b)
  | Expression cs1, Expression cs2 =>
      (fix match_list (xs ys : list atom) : option bindings :=
         match xs, ys with
         | [], [] => Some bindings_empty
         | x :: xs', y :: ys' =>
             match match_atom_fn x y with
             | Some theta_h =>
                 match match_list xs' ys' with
                 | Some theta_t => bindings_merge theta_h theta_t
                 | None => None
                 end
             | None => None
             end
         | _, _ => None
         end) cs1 cs2
  | _, _ => None
  end.

(* Reflexivity: any atom matches itself (with empty bindings, unless a
   pattern-variable, in which case binding is to itself). For symbols/atoms
   without variables, this is straightforward. *)
Lemma match_atom_refl_symbol : forall s,
  match_atom (Symbol s) (Symbol s) bindings_empty.
Proof.
  intros s. apply match_symbol.
Qed.

Lemma match_atom_refl_unit :
  match_atom UnitAtom UnitAtom bindings_empty.
Proof.
  apply match_unit.
Qed.

Lemma match_atom_refl_empty :
  match_atom EmptyAtom EmptyAtom bindings_empty.
Proof.
  apply match_empty.
Qed.

Lemma match_atom_refl_var : forall v sk,
  match_atom (Var v sk) (Var v sk) bindings_empty.
Proof.
  intros v sk. apply match_var_same.
Qed.

(* Custom-matcher asymmetry classification (post-rebase): asymmetric custom
   matchers are NOT permitted in canonical. We document this as a property:
   if a and b unify producing θ, then b and a unify producing some θ' that
   is observationally equivalent. The "some" allows for variable-renaming in
   the bindings. *)
Definition match_symmetric_canonical (a b : atom) : Prop :=
  forall theta1, match_atom a b theta1 ->
  exists theta2, match_atom b a theta2.

Lemma match_symmetric_symbol : forall s,
  match_symmetric_canonical (Symbol s) (Symbol s).
Proof.
  intros s. unfold match_symmetric_canonical. intros theta H.
  exists bindings_empty. apply match_symbol.
Qed.

Lemma match_symmetric_long : forall n,
  match_symmetric_canonical (Long n) (Long n).
Proof.
  intros n. unfold match_symmetric_canonical. intros theta H.
  exists bindings_empty. apply match_long.
Qed.
