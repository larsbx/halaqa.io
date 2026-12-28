import HanbaliCwFScopedDutiesCriteria

/-!
# Fixed-size quorum criteria from agent vectors

Research draft. Recursive predicates operate on terms in a fixed context.
The criterion evaluates them at generic witnesses to build internal CwF types.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

structure UnitStructure (C : Halaqa.HanbaliCwF) where
  unit : {Γ : C.Ctx} → C.Hukm Γ
  tt : {Γ : C.Ctx} → C.Dalil Γ unit
  unit_subst : ∀ {Δ Γ : C.Ctx} (γ : C.Subst Δ Γ),
    C.substHukm (unit (Γ := Γ)) γ = unit (Γ := Δ)

structure SumStructure (C : Halaqa.HanbaliCwF) where
  empty : {Γ : C.Ctx} → C.Hukm Γ
  sum : {Γ : C.Ctx} → C.Hukm Γ → C.Hukm Γ → C.Hukm Γ

/-- A non-dependent product is a sum with a weakened second type. -/
def prod (S : HanbaliSigma C) {Γ : C.Ctx} (A B : C.Hukm Γ) : C.Hukm Γ :=
  S.sigma A (C.substHukm B (C.p (A := A)))

private theorem weaken_single {Γ : C.Ctx} {A : C.Hukm Γ} (B : C.Hukm Γ)
    (a : C.Dalil Γ A) :
    C.substHukm (C.substHukm B (C.p (A := A))) (C.singleSubst a) = B :=
  (C.substHukm_comp B C.p (C.singleSubst a)).symm.trans
    ((congrArg (C.substHukm B) (p_singleSubst a)).trans (C.substHukm_id B))

def prodMk (S : HanbaliSigma C) {Γ : C.Ctx} {A B : C.Hukm Γ}
    (a : C.Dalil Γ A) (b : C.Dalil Γ B) : C.Dalil Γ (prod S A B) :=
  S.pair (B := C.substHukm B C.p) a (transport (weaken_single B a).symm b)

def prodSnd (S : HanbaliSigma C) {Γ : C.Ctx} {A B : C.Hukm Γ}
    (d : C.Dalil Γ (prod S A B)) : C.Dalil Γ B :=
  transport (weaken_single B (S.fst d)) (S.snd d)

theorem prod_subst (S : HanbaliSigma C) {Δ Γ : C.Ctx} (γ : C.Subst Δ Γ)
    (A B : C.Hukm Γ) :
    C.substHukm (prod S A B) γ = prod S (C.substHukm A γ) (C.substHukm B γ) := by
  let pA := C.p (A := A)
  let pPull := C.p (A := C.substHukm A γ)
  let lift := C.liftSubst (A := A) γ
  have base : C.comp pA lift = C.comp γ pPull := C.p_comp_extSubst _ _
  have weakened : C.substHukm (C.substHukm B pA) lift =
      C.substHukm (C.substHukm B γ) pPull :=
    (C.substHukm_comp B pA lift).symm.trans
      ((congrArg (C.substHukm B) base).trans (C.substHukm_comp B γ pPull))
  exact (S.sigma_subst γ A (C.substHukm B pA)).trans
    (congrArg (S.sigma (C.substHukm A γ)) weakened)

def AgentVec (S : HanbaliSigma C) (U : UnitStructure C) {Γ : C.Ctx}
    (A : C.Hukm Γ) : Nat → C.Hukm Γ
  | 0 => U.unit
  | n + 1 => prod S A (AgentVec S U A n)

theorem AgentVec.subst (S : HanbaliSigma C) (U : UnitStructure C) {Δ Γ : C.Ctx}
    (γ : C.Subst Δ Γ) (A : C.Hukm Γ) (n : Nat) :
    C.substHukm (AgentVec S U A n) γ = AgentVec S U (C.substHukm A γ) n := by
  induction n with
  | zero => exact U.unit_subst γ
  | succ n ih =>
    exact (prod_subst S γ A (AgentVec S U A n)).trans
      (congrArg (prod S (C.substHukm A γ)) ih)

def AgentVec.nil (S : HanbaliSigma C) (U : UnitStructure C) {Γ : C.Ctx}
    (A : C.Hukm Γ) : C.Dalil Γ (AgentVec S U A 0) :=
  U.tt

def AgentVec.cons (S : HanbaliSigma C) (U : UnitStructure C) {Γ : C.Ctx}
    {A : C.Hukm Γ} {n : Nat} (a : C.Dalil Γ A) (v : C.Dalil Γ (AgentVec S U A n)) :
    C.Dalil Γ (AgentVec S U A (n + 1)) :=
  prodMk S (B := AgentVec S U A n) a v

def AgentVec.head (S : HanbaliSigma C) (U : UnitStructure C) {Γ : C.Ctx}
    {A : C.Hukm Γ} {n : Nat} (v : C.Dalil Γ (AgentVec S U A (n + 1))) : C.Dalil Γ A :=
  S.fst (B := C.substHukm (AgentVec S U A n) (C.p (A := A))) v

def AgentVec.tail (S : HanbaliSigma C) (U : UnitStructure C) {Γ : C.Ctx}
    {A : C.Hukm Γ} {n : Nat} (v : C.Dalil Γ (AgentVec S U A (n + 1))) :
    C.Dalil Γ (AgentVec S U A n) :=
  prodSnd S (B := AgentVec S U A n) v

/-- One supplied distinctness judgment for each element of the vector. -/
def NotInVec (S : HanbaliSigma C) (U : UnitStructure C) {Δ : C.Ctx} {A : C.Hukm Δ}
    (Distinct : C.Dalil Δ A → C.Dalil Δ A → C.Hukm Δ) (a : C.Dalil Δ A) :
    {n : Nat} → C.Dalil Δ (AgentVec S U A n) → C.Hukm Δ
  | 0, _ => U.unit
  | n + 1, v =>
    prod S (Distinct a (AgentVec.head S U (n := n) v))
      (NotInVec S U Distinct a (AgentVec.tail S U (n := n) v))

/-- Compare the head to its tail, then repeat on the tail. -/
def AllDistinct (S : HanbaliSigma C) (U : UnitStructure C) {Δ : C.Ctx} {A : C.Hukm Δ}
    (Distinct : C.Dalil Δ A → C.Dalil Δ A → C.Hukm Δ) :
    {n : Nat} → C.Dalil Δ (AgentVec S U A n) → C.Hukm Δ
  | 0, _ => U.unit
  | n + 1, v =>
    prod S (NotInVec S U Distinct (AgentVec.head S U (n := n) v) (AgentVec.tail S U (n := n) v))
      (AllDistinct S U Distinct (AgentVec.tail S U (n := n) v))

def InVec (S : HanbaliSigma C) (U : UnitStructure C) (M : SumStructure C)
    {Δ : C.Ctx} {A : C.Hukm Δ}
    (EqRel : C.Dalil Δ A → C.Dalil Δ A → C.Hukm Δ) (a : C.Dalil Δ A) :
    {n : Nat} → C.Dalil Δ (AgentVec S U A n) → C.Hukm Δ
  | 0, _ => M.empty
  | n + 1, v =>
    M.sum (EqRel a (AgentVec.head S U (n := n) v))
      (InVec S U M EqRel a (AgentVec.tail S U (n := n) v))

/-- Package a vector with distinctness evidence. Evaluate membership over the
qualified vector and the generic queried agent. -/
def nAgentQuorumCriterion (S : HanbaliSigma C) (U : UnitStructure C) (M : SumStructure C)
    {Γ : C.Ctx} (Agent : C.Hukm Γ) (n : Nat)
    (EqRel Distinct : ∀ {Δ : C.Ctx} (γ : C.Subst Δ Γ),
      C.Dalil Δ (C.substHukm Agent γ) → C.Dalil Δ (C.substHukm Agent γ) → C.Hukm Δ) :
    SufficiencyCriterion C Γ := by
  let Vec := AgentVec S U Agent n
  let pVec := C.p (A := Vec)
  let genericVec := transport (AgentVec.subst S U pVec Agent n) (C.q (A := Vec))
  let Valid := AllDistinct S U (Distinct pVec) genericVec
  let Q := S.sigma Vec Valid
  let pQ := C.p (A := Q)
  let AgentAtQ := C.substHukm Agent pQ
  let pAgent := C.p (A := AgentAtQ)
  let toBase := C.comp pQ pAgent
  let agent := transport (C.substHukm_comp Agent pQ pAgent).symm (C.q (A := AgentAtQ))
  let genericQualified := transport (S.sigma_subst pQ Vec Valid) (C.q (A := Q))
  let vector := transport ((C.substHukm_comp Vec pQ pAgent).symm.trans
      (AgentVec.subst S U toBase Agent n))
    (C.substDalil (S.fst genericQualified) pAgent)
  exact ⟨Agent, Q, InVec S U M (EqRel toBase) agent vector⟩

end Halaqa.HanbaliCwF
