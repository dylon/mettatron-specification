(* Atoms.v — MeTTaTron atom domain inductive type + α-equivalence.

   Mirrors metta-specification/mechanization/Atoms.v with MeTTaTron
   extensions: Conjunction and Quoted variants per §03.4.2, sigil-tagged
   variables per §1.4, MORK SpaceHandle/StateHandle and MemoHandle
   per §05.

   No `Admitted`. Uses a custom strong-induction principle following
   the HE-spec pattern (`atom_strong_rect` / `atom_strong_ind`) to
   handle the nested `list atom` arguments in Expression and
   Conjunction. Reflexivity, symmetry, transitivity of α-equivalence
   are proved constructively.

   References:
     - metta-specification/mechanization/Atoms.v (induction-principle origin)
     - spec/03-atoms.md §03.4 (atom kinds)
     - spec/04-matching.md §04.8 (α-equivalence)
*)

From Stdlib Require Import List.
From Stdlib Require Import String.
From Stdlib Require Import ZArith.
From Stdlib Require Import QArith.
Import ListNotations.
Open Scope Z_scope.

(* Variable kind sigil — MeTTaTron specific *)
Inductive sigil : Type :=
  | Pattern    (* $x *)
  | SpaceRef   (* &y *)
  | Wildcard.  (* _ *)

(* Variable identity *)
Record var : Type := {
  var_name : string;
  var_id   : nat
}.

(* Atom kinds. The MeTTaTron-specific Quoted and Conjunction variants are
   added here per §03.4. *)
Inductive atom : Type :=
  | Symbol      : string -> atom
  | Var         : var -> sigil -> atom
  | Expression  : list atom -> atom
  | Long        : Z -> atom            (* in implementation, i64 *)
  | Float       : Q -> atom            (* placeholder; in implementation, f64 *)
  | StringAtom  : string -> atom
  | Bool        : bool -> atom
  | UnitAtom    : atom
  | EmptyAtom   : atom                  (* MTT Ext-3 sentinel *)
  | ErrorAtom   : atom -> atom -> atom  (* (error msg) 2-form *)
  | TypeAtom    : atom -> atom
  | Conjunction : list atom -> atom    (* MTT *)
  | Quoted      : atom -> atom          (* MTT *)
  | SpaceHandle : nat -> atom
  | StateHandle : nat -> atom
  | MemoHandle  : nat -> atom.          (* MTT *)

(* ForallT — Type-valued analog of Forall, used for Type-level strong
   recursion (eg decision procedures). *)
Inductive ForallT {A : Type} (P : A -> Type) : list A -> Type :=
  | ForallT_nil  : ForallT P []
  | ForallT_cons : forall x xs, P x -> ForallT P xs -> ForallT P (x :: xs).

(* Strong recursion principle for atoms — Type-valued. Coq's auto-
   generated atom_rect treats the [list atom] args of Expression and
   Conjunction as opaque. atom_strong_rect provides ForallT inductive
   hypotheses on those children. *)
Section AtomRect.
  Variable P : atom -> Type.
  Hypothesis HSymbol      : forall s, P (Symbol s).
  Hypothesis HVar         : forall v sk, P (Var v sk).
  Hypothesis HExpression  : forall cs, ForallT P cs -> P (Expression cs).
  Hypothesis HLong        : forall n, P (Long n).
  Hypothesis HFloat       : forall q, P (Float q).
  Hypothesis HStringAtom  : forall s, P (StringAtom s).
  Hypothesis HBool        : forall b, P (Bool b).
  Hypothesis HUnitAtom    : P UnitAtom.
  Hypothesis HEmptyAtom   : P EmptyAtom.
  Hypothesis HErrorAtom   : forall a d, P a -> P d -> P (ErrorAtom a d).
  Hypothesis HTypeAtom    : forall a, P a -> P (TypeAtom a).
  Hypothesis HConjunction : forall cs, ForallT P cs -> P (Conjunction cs).
  Hypothesis HQuoted      : forall a, P a -> P (Quoted a).
  Hypothesis HSpaceHandle : forall h, P (SpaceHandle h).
  Hypothesis HStateHandle : forall h, P (StateHandle h).
  Hypothesis HMemoHandle  : forall h, P (MemoHandle h).

  Fixpoint atom_strong_rect (a : atom) : P a :=
    match a with
    | Symbol s        => HSymbol s
    | Var v sk        => HVar v sk
    | Expression cs   => HExpression cs
        ((fix list_rec (xs : list atom) : ForallT P xs :=
            match xs with
            | []       => ForallT_nil P
            | x :: xs' => ForallT_cons P x xs' (atom_strong_rect x) (list_rec xs')
            end) cs)
    | Long n          => HLong n
    | Float q         => HFloat q
    | StringAtom s    => HStringAtom s
    | Bool b          => HBool b
    | UnitAtom        => HUnitAtom
    | EmptyAtom       => HEmptyAtom
    | ErrorAtom a d   => HErrorAtom a d (atom_strong_rect a) (atom_strong_rect d)
    | TypeAtom a      => HTypeAtom a (atom_strong_rect a)
    | Conjunction cs  => HConjunction cs
        ((fix list_rec (xs : list atom) : ForallT P xs :=
            match xs with
            | []       => ForallT_nil P
            | x :: xs' => ForallT_cons P x xs' (atom_strong_rect x) (list_rec xs')
            end) cs)
    | Quoted a        => HQuoted a (atom_strong_rect a)
    | SpaceHandle h   => HSpaceHandle h
    | StateHandle h   => HStateHandle h
    | MemoHandle h    => HMemoHandle h
    end.
End AtomRect.

(* Prop-valued strong induction principle. Same shape, with Forall instead
   of ForallT for Prop-conclusion goals. *)
Section AtomInduction.
  Variable P : atom -> Prop.
  Hypothesis HSymbol      : forall s, P (Symbol s).
  Hypothesis HVar         : forall v sk, P (Var v sk).
  Hypothesis HExpression  : forall cs, Forall P cs -> P (Expression cs).
  Hypothesis HLong        : forall n, P (Long n).
  Hypothesis HFloat       : forall q, P (Float q).
  Hypothesis HStringAtom  : forall s, P (StringAtom s).
  Hypothesis HBool        : forall b, P (Bool b).
  Hypothesis HUnitAtom    : P UnitAtom.
  Hypothesis HEmptyAtom   : P EmptyAtom.
  Hypothesis HErrorAtom   : forall a d, P a -> P d -> P (ErrorAtom a d).
  Hypothesis HTypeAtom    : forall a, P a -> P (TypeAtom a).
  Hypothesis HConjunction : forall cs, Forall P cs -> P (Conjunction cs).
  Hypothesis HQuoted      : forall a, P a -> P (Quoted a).
  Hypothesis HSpaceHandle : forall h, P (SpaceHandle h).
  Hypothesis HStateHandle : forall h, P (StateHandle h).
  Hypothesis HMemoHandle  : forall h, P (MemoHandle h).

  Fixpoint atom_strong_ind (a : atom) : P a :=
    match a with
    | Symbol s        => HSymbol s
    | Var v sk        => HVar v sk
    | Expression cs   => HExpression cs
        ((fix list_ind (xs : list atom) : Forall P xs :=
            match xs with
            | []       => Forall_nil P
            | x :: xs' => Forall_cons x (atom_strong_ind x) (list_ind xs')
            end) cs)
    | Long n          => HLong n
    | Float q         => HFloat q
    | StringAtom s    => HStringAtom s
    | Bool b          => HBool b
    | UnitAtom        => HUnitAtom
    | EmptyAtom       => HEmptyAtom
    | ErrorAtom a d   => HErrorAtom a d (atom_strong_ind a) (atom_strong_ind d)
    | TypeAtom a      => HTypeAtom a (atom_strong_ind a)
    | Conjunction cs  => HConjunction cs
        ((fix list_ind (xs : list atom) : Forall P xs :=
            match xs with
            | []       => Forall_nil P
            | x :: xs' => Forall_cons x (atom_strong_ind x) (list_ind xs')
            end) cs)
    | Quoted a        => HQuoted a (atom_strong_ind a)
    | SpaceHandle h   => HSpaceHandle h
    | StateHandle h   => HStateHandle h
    | MemoHandle h    => HMemoHandle h
    end.
End AtomInduction.

(* Free variables. MTT extension: wildcards do not contribute (anonymous);
   pattern and spaceref vars are free per §1.4. *)
Fixpoint fv (a : atom) : list var :=
  match a with
  | Symbol _ => []
  | Var v Pattern => [v]
  | Var v SpaceRef => [v]
  | Var _ Wildcard => []
  | Expression cs => fold_left (fun acc c => acc ++ fv c) cs []
  | Long _ => []
  | Float _ => []
  | StringAtom _ => []
  | Bool _ => []
  | UnitAtom => []
  | EmptyAtom => []
  | ErrorAtom _ d => fv d
  | TypeAtom inner => fv inner
  | Conjunction cs => fold_left (fun acc c => acc ++ fv c) cs []
  | Quoted q => fv q
  | SpaceHandle _ => []
  | StateHandle _ => []
  | MemoHandle _ => []
  end.

(* α-equivalence — defined inductively per §04.8.
   Renaming preserves the variable's name but ignores `var_id`. *)
Inductive alpha_equiv : atom -> atom -> Prop :=
  | aeq_symbol : forall s, alpha_equiv (Symbol s) (Symbol s)
  | aeq_long   : forall n, alpha_equiv (Long n) (Long n)
  | aeq_float  : forall q, alpha_equiv (Float q) (Float q)
  | aeq_string : forall s, alpha_equiv (StringAtom s) (StringAtom s)
  | aeq_bool   : forall b, alpha_equiv (Bool b) (Bool b)
  | aeq_unit   : alpha_equiv UnitAtom UnitAtom
  | aeq_empty  : alpha_equiv EmptyAtom EmptyAtom
  | aeq_var_renaming : forall v1 v2 sk,
      var_name v1 = var_name v2 ->
      alpha_equiv (Var v1 sk) (Var v2 sk)
  | aeq_expression : forall cs1 cs2,
      Forall2 alpha_equiv cs1 cs2 ->
      alpha_equiv (Expression cs1) (Expression cs2)
  | aeq_conjunction : forall cs1 cs2,
      Forall2 alpha_equiv cs1 cs2 ->
      alpha_equiv (Conjunction cs1) (Conjunction cs2)
  | aeq_quoted : forall q1 q2,
      alpha_equiv q1 q2 ->
      alpha_equiv (Quoted q1) (Quoted q2)
  | aeq_typeatom : forall a1 a2,
      alpha_equiv a1 a2 ->
      alpha_equiv (TypeAtom a1) (TypeAtom a2)
  | aeq_error : forall a1 d1 a2 d2,
      alpha_equiv a1 a2 ->
      alpha_equiv d1 d2 ->
      alpha_equiv (ErrorAtom a1 d1) (ErrorAtom a2 d2)
  | aeq_space : forall h1 h2,
      h1 = h2 ->
      alpha_equiv (SpaceHandle h1) (SpaceHandle h2)
  | aeq_state : forall h1 h2,
      h1 = h2 ->
      alpha_equiv (StateHandle h1) (StateHandle h2)
  | aeq_memo : forall h1 h2,
      h1 = h2 ->
      alpha_equiv (MemoHandle h1) (MemoHandle h2).

(* Reflexivity. Proved constructively using the strong induction principle
   so the Forall hypotheses on Expression/Conjunction children carry the
   reflexivity proofs into the Forall2 constructor. *)
Theorem alpha_equiv_refl : forall a, alpha_equiv a a.
Proof.
  induction a using atom_strong_ind.
  - apply aeq_symbol.
  - apply aeq_var_renaming. reflexivity.
  - apply aeq_expression.
    induction H as [| x xs Hx Hxs IH].
    + apply Forall2_nil.
    + apply Forall2_cons; auto.
  - apply aeq_long.
  - apply aeq_float.
  - apply aeq_string.
  - apply aeq_bool.
  - apply aeq_unit.
  - apply aeq_empty.
  - apply aeq_error; assumption.
  - apply aeq_typeatom; assumption.
  - apply aeq_conjunction.
    induction H as [| x xs Hx Hxs IH].
    + apply Forall2_nil.
    + apply Forall2_cons; auto.
  - apply aeq_quoted; assumption.
  - apply aeq_space; reflexivity.
  - apply aeq_state; reflexivity.
  - apply aeq_memo; reflexivity.
Qed.

(* Symmetry and transitivity of α-equivalence — proved constructively
   using the strong induction principle plus Forall2 IH propagation
   helpers. *)

(* Helper: lifting a per-element `sym` IH (encoded as `Forall`) to a
   `Forall2`-swap. *)
Lemma Forall2_alpha_sym_via_Forall :
  forall cs1,
    Forall (fun x => forall b, alpha_equiv x b -> alpha_equiv b x) cs1 ->
    forall cs2, Forall2 alpha_equiv cs1 cs2 -> Forall2 alpha_equiv cs2 cs1.
Proof.
  intros cs1 Hsym.
  induction Hsym as [| x xs Hx Hxs IH]; intros cs2 H2.
  - inversion H2; subst. apply Forall2_nil.
  - inversion H2; subst.
    apply Forall2_cons.
    + apply Hx. assumption.
    + apply IH. assumption.
Qed.

(* Helper: lifting a per-element `trans` IH to a `Forall2`-trans. *)
Lemma Forall2_alpha_trans_via_Forall :
  forall cs1,
    Forall (fun x =>
              forall y z, alpha_equiv x y -> alpha_equiv y z -> alpha_equiv x z) cs1 ->
    forall cs2 cs3,
      Forall2 alpha_equiv cs1 cs2 ->
      Forall2 alpha_equiv cs2 cs3 ->
      Forall2 alpha_equiv cs1 cs3.
Proof.
  intros cs1 Htr.
  induction Htr as [| x xs Hx Hxs IH]; intros cs2 cs3 H12 H23.
  - inversion H12; subst. inversion H23; subst. apply Forall2_nil.
  - inversion H12; subst. inversion H23; subst.
    apply Forall2_cons.
    + eapply Hx; eassumption.
    + eapply IH; eassumption.
Qed.

Theorem alpha_equiv_sym : forall x y, alpha_equiv x y -> alpha_equiv y x.
Proof.
  intros x. induction x using atom_strong_ind; intros y H'; inversion H'; subst.
  - apply aeq_symbol.
  - apply aeq_var_renaming. symmetry. assumption.
  - apply aeq_expression. eapply (Forall2_alpha_sym_via_Forall cs H). eassumption.
  - apply aeq_long.
  - apply aeq_float.
  - apply aeq_string.
  - apply aeq_bool.
  - apply aeq_unit.
  - apply aeq_empty.
  - apply aeq_error; auto.
  - apply aeq_typeatom; auto.
  - apply aeq_conjunction. eapply (Forall2_alpha_sym_via_Forall cs H). eassumption.
  - apply aeq_quoted; auto.
  - apply aeq_space. reflexivity.
  - apply aeq_state. reflexivity.
  - apply aeq_memo. reflexivity.
Qed.

Theorem alpha_equiv_trans :
  forall x y z, alpha_equiv x y -> alpha_equiv y z -> alpha_equiv x z.
Proof.
  intros x. induction x using atom_strong_ind; intros y z H1 H2;
    inversion H1; subst; inversion H2; subst.
  - apply aeq_symbol.
  - apply aeq_var_renaming. transitivity (var_name v2); assumption.
  - apply aeq_expression. eapply (Forall2_alpha_trans_via_Forall cs H); eassumption.
  - apply aeq_long.
  - apply aeq_float.
  - apply aeq_string.
  - apply aeq_bool.
  - apply aeq_unit.
  - apply aeq_empty.
  - apply aeq_error; eauto.
  - apply aeq_typeatom; eauto.
  - apply aeq_conjunction. eapply (Forall2_alpha_trans_via_Forall cs H); eassumption.
  - apply aeq_quoted; eauto.
  - apply aeq_space. reflexivity.
  - apply aeq_state. reflexivity.
  - apply aeq_memo. reflexivity.
Qed.
