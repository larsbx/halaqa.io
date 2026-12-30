import HanbaliCwFWitnessDesignation

/-!
# Bearer-specific obligations

Research draft. All normative premises and receipt judgments come from a
governing policy for this duty and context. A factual assignment concerns the
bearer's own necessary contribution. An executive assignment carries an exact
seat and act, which may be to ensure the outcome or to perform personally.
-/

namespace Halaqa.HanbaliCwF

variable {C : Halaqa.HanbaliCwF}

inductive PersonalAct
  | performPersonally
  | ensurePerformance
  deriving DecidableEq

inductive PersonalAssignment {Γ : C.Ctx} (D : Duty C Γ) where
  | factual (bearer : D.Bearer)
  | executive (seat : Designation D) (act : PersonalAct)

structure PersonalPolicy {Γ : C.Ctx} (authority : AuthorityPolicy C) (D : Duty C Γ) where
  live : Prop
  feasible : D.Unit → Prop
  needsContribution : D.Bearer → D.Unit → Prop
  approvesFactual : authority.Issuer → D.Bearer → Prop
  approvesAct : authority.Issuer → Designation D → PersonalAct → Prop
  ownPerformance : D.Bearer → Option D.Unit → C.Hukm Γ
  assurance : Designation D → C.Hukm Γ
  alternativeRelease : PersonalAssignment D → C.Hukm Γ

/-- A bearer is indispensable when there is a feasible sufficient unit and
every feasible sufficient unit needs that bearer's contribution. -/
def PersonalPolicy.Indispensable {Γ : C.Ctx} {authority : AuthorityPolicy C} {D : Duty C Γ}
    (rule : PersonalPolicy authority D) (bearer : D.Bearer) : Prop :=
  (∃ unit, rule.feasible unit) ∧
    ∀ unit, rule.feasible unit → rule.needsContribution bearer unit

def PersonalPolicy.receipt {Γ : C.Ctx} {authority : AuthorityPolicy C} {D : Duty C Γ}
    (rule : PersonalPolicy authority D) (assignment : PersonalAssignment D) : C.Hukm Γ :=
  match assignment with
  | .factual bearer => rule.ownPerformance bearer none
  | .executive seat .performPersonally => rule.ownPerformance seat.bearer (some seat.unit)
  | .executive seat .ensurePerformance => rule.assurance seat

inductive PersonalObligation {Γ : C.Ctx} {authority : AuthorityPolicy C}
    {D : Duty C Γ} (rule : PersonalPolicy authority D) (issuer : authority.Issuer) :
    PersonalAssignment D → Prop where
  | factual {bearer : D.Bearer}
      (communal : D.mode = .fardKifayah)
      (standing : C.Dalil Γ (authority.Standing issuer D))
      (live : rule.live)
      (necessary : rule.Indispensable bearer)
      (approved : rule.approvesFactual issuer bearer) :
      PersonalObligation rule issuer (.factual bearer)
  | executive {seat : Designation D} {act : PersonalAct}
      (communal : D.mode = .fardKifayah)
      (standing : C.Dalil Γ (authority.Standing issuer D))
      (live : rule.live)
      (approved : rule.approvesAct issuer seat act) :
      PersonalObligation rule issuer (.executive seat act)

theorem ScopedRuling.executiveObligation {Γ : C.Ctx} {authority : AuthorityPolicy C}
    {designates : ExecutiveApproval authority} (r : ScopedRuling authority designates Γ)
    (rule : PersonalPolicy authority r.duty) {seat : Designation r.duty} {act : PersonalAct}
    (basis : r.basis = .executive seat)
    (live : rule.live)
    (approved : designates r.issuer r.duty seat → rule.approvesAct r.issuer seat act) :
    PersonalObligation rule r.issuer (.executive seat act) := by
  have seatApproval : designates r.issuer r.duty seat := by
    simpa only [basis, RulingBasis.Approved] using r.approved
  exact .executive r.communal r.standing live (approved seatApproval)

/-- An accepted receipt or alternative release criterion at this context. -/
def PersonalFulfillment {Γ : C.Ctx} {authority : AuthorityPolicy C} {D : Duty C Γ}
    (rule : PersonalPolicy authority D) (assignment : PersonalAssignment D) : Prop :=
  Nonempty (C.Dalil Γ (rule.receipt assignment)) ∨
    Nonempty (C.Dalil Γ (rule.alternativeRelease assignment))

/-- A personal release cites an obligation and its own receipt judgment or
an alternate release criterion supplied by the governing policy. -/
def PersonalReleased {Γ : C.Ctx} {authority : AuthorityPolicy C} {D : Duty C Γ}
    (rule : PersonalPolicy authority D) (issuer : authority.Issuer)
    (assignment : PersonalAssignment D) : Prop :=
  PersonalObligation rule issuer assignment ∧ PersonalFulfillment rule assignment

/-- For one fixed assignment and issuer, the release judgment is checked at
its own observation context in time. Later policy versions can revoke new
effects while preserving the historical result. -/
def PersonalReleasedBy {Γ : C.Ctx} {authority : AuthorityPolicy C} {D : Duty C Γ}
    (policyAt : Nat → PersonalPolicy authority D) (issuer : authority.Issuer)
    (assignment : PersonalAssignment D) (n : Nat) : Prop :=
  ContextAlgebra.Temporal.EstablishedBy
    (fun m => PersonalReleased (policyAt m) issuer assignment) n

theorem personal_release_history_persists {Γ : C.Ctx} {authority : AuthorityPolicy C}
    {D : Duty C Γ} {policyAt : Nat → PersonalPolicy authority D}
    {issuer : authority.Issuer} {assignment : PersonalAssignment D} {n k : Nat}
    (recorded : PersonalReleased (policyAt n) issuer assignment) (later : n ≤ k) :
    PersonalReleasedBy policyAt issuer assignment k :=
  ⟨n, later, recorded⟩

theorem no_factual_obligation_without_approval {Γ : C.Ctx}
    {authority : AuthorityPolicy C} {D : Duty C Γ} {rule : PersonalPolicy authority D}
    {issuer : authority.Issuer} {bearer : D.Bearer}
    (refused : ¬ rule.approvesFactual issuer bearer) :
    ¬ PersonalObligation rule issuer (.factual bearer) := by
  intro obligation
  cases obligation with
  | factual _ _ _ _ approval => exact refused approval

end Halaqa.HanbaliCwF
