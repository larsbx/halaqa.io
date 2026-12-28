import HanbaliCwF

/-!
# Dependent discharge evidence

Research draft. The product represents a derivation at the generic qualified
witness. The sum records a qualified witness together with discharge evidence.
A scoped duty rule supplies the criterion for discharge.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

/-- Transport a derivation within the judgment family of a fixed context. -/
def transport {Γ : C.Ctx} {A B : C.Hukm Γ} (eq : A = B)
    (term : C.Dalil Γ A) : C.Dalil Γ B :=
  cast (congrArg (C.Dalil Γ) eq) term

/-- Transport changes the judgment index of a derivation. -/
theorem transport_heq {Γ : C.Ctx} {A B : C.Hukm Γ} (eq : A = B)
    (t : C.Dalil Γ A) : transport eq t ≍ t := by
  cases eq
  rfl

/-- Iterated and composed term substitutions, with their respective indices. -/
theorem substDalil_comp_heq {Θ Δ Γ : C.Ctx} {A : C.Hukm Γ}
    (t : C.Dalil Γ A) (τ : C.Subst Δ Γ) (γ : C.Subst Θ Δ) :
    C.substDalil (C.substDalil t τ) γ ≍ C.substDalil t (C.comp τ γ) :=
  (heq_of_eq (C.substDalil_comp t τ γ).symm).trans
    (transport_heq (C.substHukm_comp A τ γ) (C.substDalil t (C.comp τ γ)))

private theorem transport_symm_cancel {Γ : C.Ctx} {A B : C.Hukm Γ}
    (eq : A = B) (term : C.Dalil Γ B) :
    transport eq (transport eq.symm term) = term := by
  cases eq
  rfl

private theorem transport_trans {Γ : C.Ctx} {A B D : C.Hukm Γ}
    (ab : A = B) (bd : B = D) (t : C.Dalil Γ A) :
    transport (ab.trans bd) t = transport bd (transport ab t) := by
  cases ab
  cases bd
  rfl

private theorem transport_substDalil {Δ Γ : C.Ctx} {A : C.Hukm Γ}
    (a : C.Dalil Γ A) {γ δ : C.Subst Δ Γ} (eq : γ = δ) :
    transport (congrArg (fun ρ => C.substHukm A ρ) eq) (C.substDalil a γ) =
      C.substDalil a δ := by
  cases eq
  rfl

def liftSubst (C : Halaqa.HanbaliCwF) {Δ Γ : C.Ctx} {A : C.Hukm Γ} (γ : C.Subst Δ Γ) :
    C.Subst (C.ext Δ (C.substHukm A γ)) (C.ext Γ A) :=
  C.extSubst (A := A) (C.comp γ (C.p (A := C.substHukm A γ)))
    (transport (C.substHukm_comp A γ C.p).symm C.q)

/-- The projection of a lifted substitution is the original substitution
after forgetting the reindexed witness. -/
theorem p_liftSubst {Δ Γ : C.Ctx} {A : C.Hukm Γ} (γ : C.Subst Δ Γ) :
    C.comp (C.p (A := A)) (C.liftSubst (A := A) γ) =
      C.comp γ (C.p (A := C.substHukm A γ)) :=
  C.p_comp_extSubst (A := A) _ _

/-- Pulling the generic witness along a lifted substitution recovers the
generic witness in the refined extension. -/
theorem q_liftSubst_heq {Δ Γ : C.Ctx} {A : C.Hukm Γ} (γ : C.Subst Δ Γ) :
    C.substDalil (C.q (A := A)) (C.liftSubst (A := A) γ) ≍
      C.q (A := C.substHukm A γ) := by
  let p := C.p (A := C.substHukm A γ)
  let q := C.q (A := C.substHukm A γ)
  let eq := (C.substHukm_comp A γ p).symm
  let lift := C.liftSubst (A := A) γ
  let raw := C.substDalil (C.q (A := A)) lift
  let indexEq := (C.substHukm_comp A C.p lift).symm.trans
    (congrArg (fun δ => C.substHukm A δ) (p_liftSubst (A := A) γ))
  have beta : transport indexEq raw = transport eq q :=
    C.q_subst_extSubst (A := A) (C.comp γ p) (transport eq q)
  exact ((transport_heq indexEq raw).symm.trans (heq_of_eq beta)).trans
    (transport_heq eq q)

def singleSubst (C : Halaqa.HanbaliCwF) {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) :
    C.Subst Γ (C.ext Γ A) :=
  C.extSubst (A := A) (C.id Γ) (transport (C.substHukm_id A).symm a)

theorem p_singleSubst {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) :
    C.comp (C.p (A := A)) (C.singleSubst a) = C.id Γ :=
  C.p_comp_extSubst (A := A) _ _

/-- The chosen dependent products of a CwF, with evaluation at the generic term. -/
structure HanbaliPi (C : Halaqa.HanbaliCwF) where
  pi : {Γ : C.Ctx} → (A : C.Hukm Γ) → C.Hukm (C.ext Γ A) → C.Hukm Γ
  lam : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    C.Dalil (C.ext Γ A) B → C.Dalil Γ (pi A B)
  eval : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    C.Dalil Γ (pi A B) → C.Dalil (C.ext Γ A) B
  beta : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (b : C.Dalil (C.ext Γ A) B), eval (lam b) = b
  eta : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (f : C.Dalil Γ (pi A B)), lam (eval f) = f
  pi_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) (A : C.Hukm Γ) (B : C.Hukm (C.ext Γ A)),
    C.substHukm (pi A B) γ =
      pi (C.substHukm A γ) (C.substHukm B (C.liftSubst (A := A) γ))
  lam_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (b : C.Dalil (C.ext Γ A) B),
    transport (pi_subst γ A B) (C.substDalil (lam b) γ) =
      lam (C.substDalil b (C.liftSubst (A := A) γ))

/-- Evaluation inherits substitution stability from abstraction and its inverse laws. -/
theorem HanbaliPi.eval_subst (P : HanbaliPi C) {Δ Γ : C.Ctx}
    (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (f : C.Dalil Γ (P.pi A B)) :
    P.eval (transport (P.pi_subst γ A B) (C.substDalil f γ)) =
      C.substDalil (P.eval f) (C.liftSubst (A := A) γ) := by
  calc
    _ = P.eval (transport (P.pi_subst γ A B) (C.substDalil (P.lam (P.eval f)) γ)) :=
      congrArg (fun t => P.eval (transport (P.pi_subst γ A B) (C.substDalil t γ)))
        (P.eta f).symm
    _ = P.eval (P.lam (C.substDalil (P.eval f) (C.liftSubst (A := A) γ))) :=
      congrArg (fun t => P.eval t) (P.lam_subst γ (P.eval f))
    _ = _ := P.beta _

def HanbaliPi.app (P : HanbaliPi C) {Γ : C.Ctx} {A : C.Hukm Γ}
    {B : C.Hukm (C.ext Γ A)} (f : C.Dalil Γ (P.pi A B)) (a : C.Dalil Γ A) :
    C.Dalil Γ (C.substHukm B (C.singleSubst a)) :=
  C.substDalil (P.eval f) (C.singleSubst a)

theorem HanbaliPi.app_lam (P : HanbaliPi C) {Γ : C.Ctx} {A : C.Hukm Γ}
    {B : C.Hukm (C.ext Γ A)} (b : C.Dalil (C.ext Γ A) B) (a : C.Dalil Γ A) :
    P.app (P.lam (A := A) b) a = C.substDalil b (C.singleSubst a) :=
  congrArg (fun t => C.substDalil t (C.singleSubst a)) (P.beta b)

/-- The chosen dependent sums of a CwF. The second projection's coherence is
heterogeneous because the selected first witness indexes its judgment. -/
structure HanbaliSigma (C : Halaqa.HanbaliCwF) where
  sigma : {Γ : C.Ctx} → (A : C.Hukm Γ) → C.Hukm (C.ext Γ A) → C.Hukm Γ
  pair : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    (a : C.Dalil Γ A) → C.Dalil Γ (C.substHukm B (C.singleSubst a)) →
    C.Dalil Γ (sigma A B)
  fst : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    C.Dalil Γ (sigma A B) → C.Dalil Γ A
  snd : {Γ : C.Ctx} → {A : C.Hukm Γ} → {B : C.Hukm (C.ext Γ A)} →
    (s : C.Dalil Γ (sigma A B)) → C.Dalil Γ (C.substHukm B (C.singleSubst (fst s)))
  beta_fst : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (b : C.Dalil Γ (C.substHukm B (C.singleSubst a))),
    fst (pair (B := B) a b) = a
  beta_snd : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (b : C.Dalil Γ (C.substHukm B (C.singleSubst a))),
    transport (congrArg (fun x => C.substHukm B (C.singleSubst x)) (beta_fst a b))
      (snd (pair (B := B) a b)) = b
  eta : ∀ {Γ} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)} (s : C.Dalil Γ (sigma A B)),
    pair (B := B) (fst s) (snd s) = s
  sigma_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) (A : C.Hukm Γ) (B : C.Hukm (C.ext Γ A)),
    C.substHukm (sigma A B) γ =
      sigma (C.substHukm A γ) (C.substHukm B (C.liftSubst (A := A) γ))
  fst_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (s : C.Dalil Γ (sigma A B)),
    fst (transport (sigma_subst γ A B) (C.substDalil s γ)) = C.substDalil (fst s) γ
  snd_subst : ∀ {Δ Γ} (γ : C.Subst Δ Γ) {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (s : C.Dalil Γ (sigma A B)),
    HEq (snd (transport (sigma_subst γ A B) (C.substDalil s γ))) (C.substDalil (snd s) γ)

/-- Uniqueness holds after every refinement, with the reindexed term as center. -/
def StableUnique {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) : Prop :=
  ∀ {Δ : C.Ctx} (γ : C.Subst Δ Γ) (t : C.Dalil Δ (C.substHukm A γ)),
    t = C.substDalil a γ

/-- Testing the generic witness suffices for uniqueness after every refinement. -/
theorem stableUnique_iff_generic {Γ : C.Ctx} {A : C.Hukm Γ} (a : C.Dalil Γ A) :
    StableUnique a ↔ C.q (A := A) = C.substDalil a C.p := by
  constructor
  · intro unique
    exact unique C.p C.q
  · intro generic Δ γ t
    let s := C.extSubst (A := A) γ t
    have hp : C.comp C.p s = γ := C.p_comp_extSubst (A := A) γ t
    have hcomp := C.substHukm_comp A C.p s
    let eq := hcomp.symm.trans (congrArg (fun ρ => C.substHukm A ρ) hp)
    have reindex : transport hcomp (C.substDalil a (C.comp C.p s)) =
        C.substDalil (C.substDalil a C.p) s :=
      C.substDalil_comp a C.p s
    calc
      t = transport eq (C.substDalil C.q s) := (C.q_subst_extSubst (A := A) γ t).symm
      _ = transport eq (C.substDalil (C.substDalil a C.p) s) :=
        congrArg (fun b => transport eq (C.substDalil b s)) generic
      _ = C.substDalil a γ := by
        let baseEq := congrArg (fun ρ => C.substHukm A ρ) hp
        have uncompose : transport hcomp.symm (C.substDalil (C.substDalil a C.p) s) =
            C.substDalil a (C.comp C.p s) :=
          (congrArg (transport hcomp.symm) reindex.symm).trans
            (transport_symm_cancel hcomp.symm _)
        exact (transport_trans hcomp.symm baseEq _).trans
          ((congrArg (transport baseEq) uncompose).trans (transport_substDalil a hp))

private theorem factor_of_stableUnique {Γ Δ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (unique : StableUnique a) (s : C.Subst Δ (C.ext Γ A)) :
    s = C.extSubst (A := A) (C.comp C.p s) (C.substDalil a (C.comp C.p s)) := by
  let γ := C.comp (C.p (A := A)) s
  let t := transport (C.substHukm_comp A C.p s).symm (C.substDalil C.q s)
  exact (C.extSubst_uniq s).trans
    (congrArg (fun b => C.extSubst (A := A) γ b) (unique γ t))

theorem single_comp_p_of_stableUnique {Γ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (unique : StableUnique a) :
    C.comp (C.singleSubst a) C.p = C.id (C.ext Γ A) := by
  have h : C.comp C.p (C.comp (C.singleSubst a) C.p) = C.comp C.p (C.id (C.ext Γ A)) := by
    rw [← C.comp_assoc, p_singleSubst, C.id_comp, C.comp_id]
  exact (factor_of_stableUnique unique _).trans
    ((congrArg (fun γ => C.extSubst (A := A) γ (C.substDalil a γ)) h).trans
      (factor_of_stableUnique unique _).symm)

theorem single_comp_p_of_generic {Γ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (generic : C.q (A := A) = C.substDalil a C.p) :
    C.comp (C.singleSubst a) C.p = C.id (C.ext Γ A) :=
  single_comp_p_of_stableUnique ((stableUnique_iff_generic a).mpr generic)

theorem witness_eq_of_stableUnique {Γ : C.Ctx} {A : C.Hukm Γ}
    {a : C.Dalil Γ A} (unique : StableUnique a) (t : C.Dalil Γ A) : t = a := by
  let e := C.substHukm_id A
  have ht := unique (C.id Γ) (transport e.symm t)
  have ht' := congrArg (transport e) ht
  exact (by
    have hcancel : transport e (transport e.symm t) = t := by
      exact transport_symm_cancel e t
    exact hcancel.symm.trans (ht'.trans (C.substDalil_id a)))

/-- Stable uniqueness turns a communal discharge into generic discharge. -/
def communalToIndividual (P : HanbaliPi C) (S : HanbaliSigma C)
    {Γ : C.Ctx} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (unique : StableUnique a) (witness : C.Dalil Γ (S.sigma A B)) :
    C.Dalil Γ (P.pi A B) := by
  have h := witness_eq_of_stableUnique unique (S.fst witness)
  have b := transport (congrArg (fun x => C.substHukm B (C.singleSubst x)) h) (S.snd witness)
  let s := C.singleSubst a
  let p := C.p (A := A)
  have eq : C.substHukm (C.substHukm B s) p = B :=
    (C.substHukm_comp B s p).symm.trans
      ((congrArg (fun γ => C.substHukm B γ) (single_comp_p_of_stableUnique unique)).trans
        (C.substHukm_id B))
  exact P.lam (transport eq (C.substDalil b p))

/-- The generic equation supplies the full uniqueness premise of discharge. -/
def communalToIndividualOfGeneric (P : HanbaliPi C) (S : HanbaliSigma C)
    {Γ : C.Ctx} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (generic : C.q (A := A) = C.substDalil a C.p)
    (witness : C.Dalil Γ (S.sigma A B)) : C.Dalil Γ (P.pi A B) :=
  communalToIndividual P S a ((stableUnique_iff_generic a).mpr generic) witness

def individualToCommunal (P : HanbaliPi C) (S : HanbaliSigma C)
    {Γ : C.Ctx} {A : C.Hukm Γ} {B : C.Hukm (C.ext Γ A)}
    (a : C.Dalil Γ A) (f : C.Dalil Γ (P.pi A B)) : C.Dalil Γ (S.sigma A B) :=
  S.pair (B := B) a (P.app f a)

end Halaqa.HanbaliCwF
