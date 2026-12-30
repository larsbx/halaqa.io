import HanbaliCwFScopedDuties

/-!
# Charter scope and sufficient performing units

Research draft. A charter supplies an approval predicate and a proof that
approval carries along its declared refinements. Sufficiency criteria build
the performance type consumed by a duty, with a separate participation type.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

/-- A preservation law for existing approvals along charter-scoped refinements. -/
structure CharterApproval (C : Halaqa.HanbaliCwF)
    (adopted : {Γ : C.Ctx} → Duty C Γ → Prop) where
  inScope : {Δ Γ : C.Ctx} → Duty C Γ → C.Subst Δ Γ → Prop
  preserves : ∀ {Δ Γ : C.Ctx} (D : Duty C Γ) (γ : C.Subst Δ Γ),
    adopted D → inScope D γ → adopted (D.subst γ)

/-- A source approval can be cited at the destination along a scoped refinement. -/
def Taayyun.carry {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop}
    (r : Taayyun D adopted) (charter : CharterApproval C adopted) (γ : C.Subst Δ Γ)
    (inScope : charter.inScope D γ) : Taayyun (D.subst γ) adopted :=
  r.subst γ (charter.preserves D γ r.approved inScope)

theorem Taayyun.carried_evidence {Δ Γ : C.Ctx} {D : Duty C Γ}
    {adopted : {Θ : C.Ctx} → Duty C Θ → Prop}
    (r : Taayyun D adopted) (charter : CharterApproval C adopted) (γ : C.Subst Δ Γ)
    (inScope : charter.inScope D γ) (P : HanbaliPi C) :
    C.substHukm (r.evidenceType P) γ = (r.carry charter γ inScope).evidenceType P :=
  r.evidenceType_subst γ (charter.preserves D γ r.approved inScope) P

/-- Participation is available to clients that need it. Constructing a duty
uses the type of sufficient units and its performance evidence. -/
structure SufficiencyCriterion (C : Halaqa.HanbaliCwF) (Γ : C.Ctx) where
  Agent : C.Hukm Γ
  Qualified : C.Hukm Γ
  Member : C.Hukm (C.ext (C.ext Γ Qualified) (C.substHukm Agent (C.p (A := Qualified))))

def SufficiencyCriterion.toDuty {Γ : C.Ctx} (criterion : SufficiencyCriterion C Γ)
    (mode : DutyMode) (liable : C.Hukm Γ)
    (discharge : C.Hukm (C.ext Γ criterion.Qualified)) : Duty C Γ :=
  ⟨mode, liable, criterion.Qualified, discharge⟩

/-- The equality judgment for the selected individual is supplied by the model. -/
def singleAgentCriterion {Γ : C.Ctx} (Agent : C.Hukm Γ)
    (equality : C.Hukm (C.ext (C.ext Γ Agent) (C.substHukm Agent (C.p (A := Agent))))) :
    SufficiencyCriterion C Γ :=
  ⟨Agent, Agent, equality⟩

/-- Qualify a candidate coalition by pairing it with its threshold evidence.
Membership is reindexed along the map that projects out the coalition. -/
def coalitionQuorumCriterion (S : HanbaliSigma C) {Γ : C.Ctx}
    (Agent Coalition : C.Hukm Γ) (MeetsQuorum : C.Hukm (C.ext Γ Coalition))
    (InCoalition :
      C.Hukm (C.ext (C.ext Γ Coalition) (C.substHukm Agent (C.p (A := Coalition))))) :
    SufficiencyCriterion C Γ := by
  let Q := S.sigma Coalition MeetsQuorum
  let pQ := C.p (A := Q)
  let pCoalition := C.p (A := Coalition)
  let witness := transport (S.sigma_subst pQ Coalition MeetsQuorum) (C.q (A := Q))
  let project := C.extSubst (A := Coalition) pQ (S.fst witness)
  have base : C.comp pCoalition project = pQ := C.p_comp_extSubst pQ (S.fst witness)
  have agents : C.substHukm (C.substHukm Agent pCoalition) project = C.substHukm Agent pQ :=
    (C.substHukm_comp Agent pCoalition project).symm.trans
      (congrArg (fun γ => C.substHukm Agent γ) base)
  let A := C.substHukm Agent pQ
  let pAgent := C.p (A := A)
  have eq : C.substHukm (C.substHukm Agent pCoalition) (C.comp project pAgent) =
      C.substHukm A pAgent :=
    (C.substHukm_comp (C.substHukm Agent pCoalition) project pAgent).trans
      (congrArg (fun B => C.substHukm B pAgent) agents)
  let projectWithAgent := C.extSubst (A := C.substHukm Agent pCoalition)
    (C.comp project pAgent) (transport eq.symm (C.q (A := A)))
  exact ⟨Agent, Q, C.substHukm InCoalition projectWithAgent⟩

/-- Unpack the generic pair in the sum extension to evaluate the supplied
two-agent eligibility criterion. -/
def pairQuorumType (S : HanbaliSigma C) {Γ : C.Ctx} (Agent : C.Hukm Γ)
    (Distinct : C.Hukm (C.ext (C.ext Γ Agent) (C.substHukm Agent (C.p (A := Agent))))) :
    C.Hukm Γ := by
  let Second := C.substHukm Agent (C.p (A := Agent))
  let Pairs := S.sigma Agent Second
  let γ := C.p (A := Pairs)
  let pair := transport (S.sigma_subst γ Agent Second) (C.q (A := Pairs))
  let lift := C.liftSubst (A := Agent) γ
  let first := C.singleSubst (S.fst pair)
  let second := transport (C.substHukm_comp Second lift first).symm (S.snd pair)
  let unpack := C.extSubst (A := Second) (C.comp lift first) second
  exact S.sigma Pairs (C.substHukm Distinct unpack)

def pairQuorumCriterion (S : HanbaliSigma C) {Γ : C.Ctx} (Agent : C.Hukm Γ)
    (Distinct : C.Hukm (C.ext (C.ext Γ Agent) (C.substHukm Agent (C.p (A := Agent)))))
    (InPair : C.Hukm (C.ext (C.ext Γ (pairQuorumType S Agent Distinct))
      (C.substHukm Agent (C.p (A := pairQuorumType S Agent Distinct))))) :
    SufficiencyCriterion C Γ :=
  ⟨Agent, pairQuorumType S Agent Distinct, InPair⟩

end Halaqa.HanbaliCwF
