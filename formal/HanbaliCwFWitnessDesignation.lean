import HanbaliCwFScopedRulings
import HanbaliCwFVectorQuorums

/-!
# Factual taʿayyun and executive designation

Research draft. Stable uniqueness converts discharge evidence. Executive
designation names a bearer and a performing unit. A bearer-specific obligation
requires the separate premises in HanbaliCwFWitnessObligations.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

/-- Liable bearers and performing units are indexed separately by a duty. -/
structure Designation {Γ : C.Ctx} (D : Duty C Γ) where
  bearer : D.Bearer
  unit : D.Unit

def Designation.subst {Δ Γ : C.Ctx} {D : Duty C Γ} (seat : Designation D)
    (γ : C.Subst Δ Γ) : Designation (D.subst γ) :=
  ⟨C.substDalil seat.bearer γ, C.substDalil seat.unit γ⟩

inductive RulingBasis {Γ : C.Ctx} (D : Duty C Γ) where
  | factual (witness : TaayyunWitness C D.Qualified)
  | executive (seat : Designation D)

def RulingBasis.subst {Δ Γ : C.Ctx} {D : Duty C Γ} (basis : RulingBasis D)
    (γ : C.Subst Δ Γ) : RulingBasis (D.subst γ) :=
  match basis with
  | .factual witness => .factual (witness.subst γ)
  | .executive seat => .executive (seat.subst γ)

abbrev ExecutiveApproval (policy : AuthorityPolicy C) :=
  {Γ : C.Ctx} → policy.Issuer → (D : Duty C Γ) → Designation D → Prop

def RulingBasis.Approved {Γ : C.Ctx} {D : Duty C Γ} (basis : RulingBasis D)
    (policy : AuthorityPolicy C) (designates : ExecutiveApproval policy)
    (issuer : policy.Issuer) : Prop :=
  match basis with
  | .factual _ => policy.approved issuer D
  | .executive seat => designates issuer D seat

/-- Both forms require standing, plus approval for their particular basis. -/
structure ScopedRuling (policy : AuthorityPolicy C) (designates : ExecutiveApproval policy)
    (Γ : C.Ctx) where
  issuer : policy.Issuer
  duty : Duty C Γ
  standing : C.Dalil Γ (policy.Standing issuer duty)
  communal : duty.mode = .fardKifayah
  basis : RulingBasis duty
  approved : basis.Approved policy designates issuer

def ScopedRuling.ofFactual {Γ : C.Ctx} {policy : AuthorityPolicy C}
    (r : AuthorityRuling policy Γ) (designates : ExecutiveApproval policy) :
    ScopedRuling policy designates Γ :=
  ⟨r.issuer, r.duty, r.standing, r.promotion.communal, .factual r.promotion.witness,
    r.promotion.approved⟩

/-- The individual duty is indexed by one designated seat. Its performance
criterion is specialized to the named unit. -/
def Designation.activeDuty {Γ : C.Ctx} {D : Duty C Γ} (seat : Designation D)
    (U : UnitStructure C) : Duty C Γ :=
  ⟨.fardAyn, U.unit, U.unit,
    C.substHukm (C.substHukm D.Discharge (C.singleSubst seat.unit)) (C.p (A := U.unit))⟩

/-- A bearer of the active duty refers to the original duty's named bearer. -/
def Designation.originalBearer {Γ : C.Ctx} {D : Duty C Γ} (seat : Designation D)
    (U : UnitStructure C) (_activeBearer : (seat.activeDuty U).Bearer) : D.Bearer :=
  seat.bearer

/-- The factual branch yields a judgment about evidence, with no bearer projection. -/
def RulingBasis.evidenceType {Γ : C.Ctx} {D : Duty C Γ} (basis : RulingBasis D)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C) : C.Hukm Γ :=
  match basis with
  | .factual _ => P.pi D.Qualified D.Discharge
  | .executive seat => (seat.activeDuty U).EvidenceType P S

abbrev RulingBasis.Evidence {Γ : C.Ctx} {D : Duty C Γ} (basis : RulingBasis D)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C) :=
  C.Dalil Γ (basis.evidenceType U P S)

abbrev ScopedRuling.Evidence {Γ : C.Ctx} {policy : AuthorityPolicy C}
    {designates : ExecutiveApproval policy} (r : ScopedRuling policy designates Γ)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C) :=
  r.basis.Evidence U P S

def Designation.activeOfPerformance {Γ : C.Ctx} {D : Duty C Γ} (seat : Designation D)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C)
    (e : D.Performance seat.unit) : (seat.activeDuty U).Discharged P S :=
  P.lam (C.substDalil e (C.p (A := U.unit)))

def Designation.performanceOfActive {Γ : C.Ctx} {D : Duty C Γ} (seat : Designation D)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C)
    (f : (seat.activeDuty U).Discharged P S) : D.Performance seat.unit := by
  let B := C.substHukm D.Discharge (C.singleSubst seat.unit)
  let projection := C.p (A := U.unit (Γ := Γ))
  let s := C.singleSubst (U.tt (Γ := Γ))
  have index : C.substHukm (C.substHukm B projection) s = B :=
    (C.substHukm_comp B projection s).symm.trans
      ((congrArg (C.substHukm B) (p_singleSubst (U.tt (Γ := Γ)))).trans (C.substHukm_id B))
  exact transport index (P.app (A := U.unit) (B := C.substHukm B projection) f U.tt)

def RulingBasis.activeToCommunal {Γ : C.Ctx} {D : Duty C Γ} (basis : RulingBasis D)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C)
    (communal : D.mode = .fardKifayah) (ev : basis.Evidence U P S) :
    D.Discharged P S := by
  apply transport (D.evidenceType_of_communal P S communal).symm
  cases basis with
  | factual witness => exact individualToCommunal P S witness.unit ev
  | executive seat => exact S.pair (B := D.Discharge) seat.unit (seat.performanceOfActive U P S ev)

def ScopedRuling.activeToCommunal {Γ : C.Ctx} {policy : AuthorityPolicy C}
    {designates : ExecutiveApproval policy} (r : ScopedRuling policy designates Γ)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C)
    (ev : r.Evidence U P S) : r.duty.Discharged P S :=
  r.basis.activeToCommunal U P S r.communal ev

def ScopedRuling.communalToActive_of_factual {Γ : C.Ctx} {policy : AuthorityPolicy C}
    {designates : ExecutiveApproval policy} (r : ScopedRuling policy designates Γ)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C)
    (witness : TaayyunWitness C r.duty.Qualified) (factual : r.basis = .factual witness)
    (ev : r.duty.Discharged P S) : r.Evidence U P S := by
  have evidence : C.Dalil Γ (P.pi r.duty.Qualified r.duty.Discharge) :=
    communalToIndividualOfGeneric P S witness.unit witness.generic
      (transport (r.duty.evidenceType_of_communal P S r.communal) ev)
  simpa only [ScopedRuling.Evidence, RulingBasis.Evidence, factual, RulingBasis.evidenceType]
    using evidence

theorem ScopedRuling.factual_discharge_iff {Γ : C.Ctx} {policy : AuthorityPolicy C}
    {designates : ExecutiveApproval policy} (r : ScopedRuling policy designates Γ)
    (U : UnitStructure C) (P : HanbaliPi C) (S : HanbaliSigma C)
    (witness : TaayyunWitness C r.duty.Qualified) (factual : r.basis = .factual witness) :
    Nonempty (r.duty.Discharged P S) ↔ Nonempty (r.Evidence U P S) :=
  ⟨fun ⟨ev⟩ => ⟨r.communalToActive_of_factual U P S witness factual ev⟩,
    fun ⟨ev⟩ => ⟨r.activeToCommunal U P S ev⟩⟩

/-- Stable uniqueness supplies both evidence maps without an authority premise. -/
theorem stableUnique_discharge_iff {Γ : C.Ctx} {D : Duty C Γ}
    (P : HanbaliPi C) (S : HanbaliSigma C) {unit : D.Unit} (unique : StableUnique unit) :
    Nonempty (C.Dalil Γ (S.sigma D.Qualified D.Discharge)) ↔
      Nonempty (C.Dalil Γ (P.pi D.Qualified D.Discharge)) :=
  ⟨fun ⟨ev⟩ => ⟨communalToIndividual P S unit unique ev⟩,
    fun ⟨ev⟩ => ⟨individualToCommunal P S unit ev⟩⟩

/-- Reindex the evidence basis and supply the legal premises at the destination. -/
def ScopedRuling.subst {Δ Γ : C.Ctx} {policy : AuthorityPolicy C}
    {designates : ExecutiveApproval policy} (r : ScopedRuling policy designates Γ)
    (γ : C.Subst Δ Γ)
    (standing : C.Dalil Δ (policy.Standing r.issuer (r.duty.subst γ)))
    (approved : (r.basis.subst γ).Approved policy designates r.issuer) :
    ScopedRuling policy designates Δ :=
  ⟨r.issuer, r.duty.subst γ, standing, r.communal, r.basis.subst γ, approved⟩

end Halaqa.HanbaliCwF
