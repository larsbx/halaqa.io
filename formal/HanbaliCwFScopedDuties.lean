import HanbaliCwFObligations

/-!
# Scoped duties above CwF performance evidence

Research draft. The governing rule supplies the incidence of liability, the
release conditions, and the scope of an adopted mode change.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

inductive DutyMode
  | fardAyn
  | fardKifayah
  deriving DecidableEq, Repr

structure Duty (C : Halaqa.HanbaliCwF) (Γ : C.Ctx) where
  mode : DutyMode
  Liable : C.Hukm Γ
  Qualified : C.Hukm Γ
  Discharge : C.Hukm (C.ext Γ Qualified)

abbrev Duty.Bearer {Γ : C.Ctx} (D : Duty C Γ) := C.Dalil Γ D.Liable
abbrev Duty.Unit {Γ : C.Ctx} (D : Duty C Γ) := C.Dalil Γ D.Qualified

abbrev Duty.Performance {Γ : C.Ctx} (D : Duty C Γ) (unit : D.Unit) :=
  C.Dalil Γ (C.substHukm D.Discharge (C.singleSubst unit))

def Duty.EvidenceType {Γ : C.Ctx} (D : Duty C Γ) (P : HanbaliPi C)
    (S : HanbaliSigma C) : C.Hukm Γ :=
  match D.mode with
  | .fardAyn => P.pi D.Qualified D.Discharge
  | .fardKifayah => S.sigma D.Qualified D.Discharge

theorem Duty.evidenceType_of_communal {Γ : C.Ctx} (D : Duty C Γ)
    (P : HanbaliPi C) (S : HanbaliSigma C) (mode : D.mode = .fardKifayah) :
    D.EvidenceType P S = S.sigma D.Qualified D.Discharge := by
  unfold Duty.EvidenceType
  rw [mode]

abbrev Duty.Discharged {Γ : C.Ctx} (D : Duty C Γ) (P : HanbaliPi C)
    (S : HanbaliSigma C) := C.Dalil Γ (D.EvidenceType P S)

/-- The adopted rule relates bearers to their own performing units and
specifies which bearers share a communal discharge. -/
structure ReleaseRule {Γ : C.Ctx} (D : Duty C Γ) where
  direct : D.Bearer → D.Unit → Prop
  communal : D.Bearer → Prop

inductive Released {Γ : C.Ctx} {D : Duty C Γ} (rule : ReleaseRule D)
    (S : HanbaliSigma C) (x : D.Bearer) where
  | byDirect (unit : D.Unit) (own : rule.direct x unit) (b : D.Performance unit) :
      Released rule S x
  | byCommunal (mode : D.mode = .fardKifayah) (covered : rule.communal x)
      (d : C.Dalil Γ (S.sigma D.Qualified D.Discharge)) :
      Released rule S x

/-- Coverage is a premise of the release theorem. In individual mode it
identifies each bearer's own unit. In communal mode it identifies the people
whose liability the sufficient performance clears. -/
structure FullReleaseCoverage {Γ : C.Ctx} {D : Duty C Γ} (rule : ReleaseRule D) where
  individual : D.mode = .fardAyn → (x : D.Bearer) → { unit : D.Unit // rule.direct x unit }
  communal : D.mode = .fardKifayah → ∀ x, rule.communal x

def fullDischargeReleasesAll {Γ : C.Ctx} {D : Duty C Γ} {rule : ReleaseRule D}
    (P : HanbaliPi C) (S : HanbaliSigma C) (coverage : FullReleaseCoverage rule)
    (ev : D.Discharged P S) (x : D.Bearer) : Released rule S x := by
  cases mode : D.mode with
  | fardAyn =>
    let own := coverage.individual mode x
    have f : C.Dalil Γ (P.pi D.Qualified D.Discharge) :=
      transport (by simp only [Duty.EvidenceType, mode]) ev
    exact .byDirect own.val own.property (P.app f own.val)
  | fardKifayah =>
    have d : C.Dalil Γ (S.sigma D.Qualified D.Discharge) :=
      transport (D.evidenceType_of_communal P S mode) ev
    exact .byCommunal mode (coverage.communal mode x) d

theorem individual_release_has_direct_evidence {Γ : C.Ctx} {D : Duty C Γ}
    {rule : ReleaseRule D} {S : HanbaliSigma C} {x : D.Bearer}
    (mode : D.mode = .fardAyn) (r : Released rule S x) :
    ∃ unit, rule.direct x unit ∧ Nonempty (D.Performance unit) := by
  cases r with
  | byDirect unit own b => exact ⟨unit, own, ⟨b⟩⟩
  | byCommunal communal _ _ => cases mode.symm.trans communal

theorem release_requires_coverage {Γ : C.Ctx} {D : Duty C Γ}
    {rule : ReleaseRule D} {S : HanbaliSigma C} {x : D.Bearer}
    (noDirect : ∀ unit, ¬ rule.direct x unit) (noCommunal : ¬ rule.communal x)
    (r : Released rule S x) : False := by
  cases r with
  | byDirect unit own _ => exact noDirect unit own
  | byCommunal _ covered _ => exact noCommunal covered

def Duty.subst {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ) : Duty C Δ where
  mode := D.mode
  Liable := C.substHukm D.Liable γ
  Qualified := C.substHukm D.Qualified γ
  Discharge := C.substHukm D.Discharge (C.liftSubst (A := D.Qualified) γ)

theorem Duty.evidence_subst {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ)
    (P : HanbaliPi C) (S : HanbaliSigma C) :
    C.substHukm (D.EvidenceType P S) γ = (D.subst γ).EvidenceType P S := by
  cases mode : D.mode with
  | fardAyn =>
    simpa only [Duty.EvidenceType, Duty.subst, mode] using P.pi_subst γ D.Qualified D.Discharge
  | fardKifayah =>
    simpa only [Duty.EvidenceType, Duty.subst, mode] using S.sigma_subst γ D.Qualified D.Discharge

def Duty.reindexDischarge {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ)
    (P : HanbaliPi C) (S : HanbaliSigma C) (ev : D.Discharged P S) :
    (D.subst γ).Discharged P S :=
  transport (D.evidence_subst γ P S) (C.substDalil ev γ)

structure TaayyunWitness (C : Halaqa.HanbaliCwF) {Γ : C.Ctx} (A : C.Hukm Γ) where
  unit : C.Dalil Γ A
  generic : C.q (A := A) = C.substDalil unit C.p

private theorem cancelTransport {Γ : C.Ctx} {A B : C.Hukm Γ} (eq : A = B)
    (t : C.Dalil Γ B) : transport eq (transport eq.symm t) = t := by
  cases eq
  rfl

theorem stableUnique_subst {Δ Γ : C.Ctx} {A : C.Hukm Γ} {a : C.Dalil Γ A}
    (unique : StableUnique a) (γ : C.Subst Δ Γ) : StableUnique (C.substDalil a γ) := by
  intro Θ δ t
  let eq := C.substHukm_comp A γ δ
  calc
    t = transport eq (transport eq.symm t) := (cancelTransport eq t).symm
    _ = transport eq (C.substDalil a (C.comp γ δ)) :=
      congrArg (transport eq) (unique (C.comp γ δ) (transport eq.symm t))
    _ = C.substDalil (C.substDalil a γ) δ := C.substDalil_comp a γ δ

def TaayyunWitness.subst {Δ Γ : C.Ctx} {A : C.Hukm Γ} (w : TaayyunWitness C A)
    (γ : C.Subst Δ Γ) : TaayyunWitness C (C.substHukm A γ) where
  unit := C.substDalil w.unit γ
  generic := by
    let p := C.p (A := A)
    let pPull := C.p (A := C.substHukm A γ)
    let lift := C.liftSubst (A := A) γ
    have project : C.comp p lift = C.comp γ pPull := p_liftSubst γ
    have lifted : C.substDalil (C.q (A := A)) lift ≍
        C.substDalil (C.substDalil w.unit p) lift :=
      heq_of_eq (congrArg (fun t => C.substDalil t lift) w.generic)
    have reindex {ρ τ : C.Subst (C.ext Δ (C.substHukm A γ)) Γ} (eq : ρ = τ) :
        C.substDalil w.unit ρ ≍ C.substDalil w.unit τ := by
      cases eq
      rfl
    have throughLift := (q_liftSubst_heq (A := A) γ).symm.trans lifted
    have alongProjection := (substDalil_comp_heq w.unit p lift).trans (reindex project)
    exact eq_of_heq
      (throughLift.trans (alongProjection.trans (substDalil_comp_heq w.unit γ pPull).symm))

/-- A governing rule approves using stable-witness evidence in this context. -/
structure Taayyun {Γ : C.Ctx} (D : Duty C Γ)
    (adopted : {Δ : C.Ctx} → Duty C Δ → Prop) where
  communal : D.mode = .fardKifayah
  witness : TaayyunWitness C D.Qualified
  approved : adopted D

def Taayyun.evidenceType {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (_r : Taayyun D adopted)
    (P : HanbaliPi C) : C.Hukm Γ :=
  P.pi D.Qualified D.Discharge

def Taayyun.communalToGeneric {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (r : Taayyun D adopted)
    (P : HanbaliPi C) (S : HanbaliSigma C) (d : D.Discharged P S) :
    C.Dalil Γ (r.evidenceType P) := by
  have ev : C.Dalil Γ (S.sigma D.Qualified D.Discharge) :=
    transport (D.evidenceType_of_communal P S r.communal) d
  exact communalToIndividualOfGeneric P S r.witness.unit r.witness.generic ev

def Taayyun.genericToCommunal {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (r : Taayyun D adopted)
    (P : HanbaliPi C) (S : HanbaliSigma C) (f : C.Dalil Γ (r.evidenceType P)) :
    D.Discharged P S :=
  transport (D.evidenceType_of_communal P S r.communal).symm
    (individualToCommunal P S r.witness.unit f)

/-- Performance and uniqueness reindex structurally. Promotion at the new
scope uses the governing rule's approval for that scope. -/
def Taayyun.subst {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop} (r : Taayyun D adopted)
    (γ : C.Subst Δ Γ) (approved : adopted (D.subst γ)) :
    Taayyun (D.subst γ) adopted :=
  ⟨r.communal, r.witness.subst γ, approved⟩

theorem Taayyun.evidenceType_subst {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop} (r : Taayyun D adopted)
    (γ : C.Subst Δ Γ) (approved : adopted (D.subst γ)) (P : HanbaliPi C) :
    C.substHukm (r.evidenceType P) γ = (r.subst γ approved).evidenceType P :=
  P.pi_subst γ D.Qualified D.Discharge

theorem no_promotion_without_approval {Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Δ : C.Ctx} → Duty C Δ → Prop} (refused : ¬ adopted D)
    (r : Taayyun D adopted) : False :=
  refused r.approved

end Halaqa.HanbaliCwF
