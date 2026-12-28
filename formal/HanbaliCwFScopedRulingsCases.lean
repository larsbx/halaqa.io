import HanbaliCwFScopedDutiesCriteriaCases
import HanbaliCwFScopedRulings

namespace Halaqa.HanbaliCwF.AuthorityRulingCases

open DischargeCases (Judgment terminal extend model products sums)
open CharterScopeCases
  (original originalRuling originalDischarge sole within withinRefinement within_scope
    outside outsideRefinement outside_approval_refused)

/-- In this fixture, only the named issuer holds standing, and the charter's
approval predicate checks the particular duty and destination independently. -/
def policy : AuthorityPolicy model where
  Issuer := Bool
  Standing := fun issuer _ => ⟨fun _ => PLift (issuer = true), fun _ _ => True⟩
  approved := fun _ duty => CharterScopeCases.approved duty

def issued : AuthorityRuling policy terminal where
  issuer := true
  duty := original
  standing := ⟨fun _ => ⟨rfl⟩, fun _ _ => True.intro⟩
  promotion := originalRuling

def governingCharter (issuer : policy.Issuer) : AuthorityCharter policy issuer where
  approval := {
    inScope := fun duty γ => CharterScopeCases.charter.inScope duty γ
    preserves := fun duty γ root scope =>
      CharterScopeCases.charter.preserves duty γ root scope }
  standing_subst := by intros; rfl

def carried : AuthorityRuling policy within :=
  issued.carry (governingCharter issued.issuer) withinRefinement within_scope

theorem active_duty_carries_within_scope :
    carried.activeDuty = issued.activeDuty.subst withinRefinement :=
  issued.activeDuty_carry (governingCharter issued.issuer) withinRefinement within_scope

def promotedDischarge : issued.activeDuty.Discharged products sums :=
  issued.transferDischarge products sums originalDischarge

def release : ReleaseRule issued.activeDuty := ⟨fun _ _ => True, fun _ => True⟩

def coverage : FullReleaseCoverage release where
  individual := fun _ _ => ⟨sole, True.intro⟩
  communal := fun _ _ => True.intro

def directEvidence :
    (unit : issued.activeDuty.Unit) ×
      { _e : issued.activeDuty.Performance unit // release.direct sole unit } :=
  issued.extractDirectDischarge (fullDischargeReleasesAll products sums coverage promotedDischarge sole)

theorem wrong_issuer_lacks_standing
    (evidence : model.Dalil terminal (policy.Standing false original)) : False :=
  Bool.noConfusion (evidence.val ()).down

theorem approval_for_unqualified_issuer : policy.approved false original :=
  originalRuling.approved

/-- An approved duty still requires standing from its named issuer. -/
theorem approval_without_standing_cannot_activate
    (r : AuthorityRuling policy terminal) (issuer : r.issuer = false)
    (sameDuty : r.duty = original) : False := by
  apply wrong_issuer_lacks_standing
  rw [← issuer, ← sameDuty]
  exact r.standing

theorem outside_refinement_retains_evidence :
    Nonempty (model.Dalil outside (policy.Standing issued.issuer (issued.duty.subst outsideRefinement))) ∧
    Nonempty (TaayyunWitness model (issued.duty.subst outsideRefinement).Qualified) :=
  ⟨⟨model.substDalil issued.standing outsideRefinement⟩,
    ⟨issued.promotion.witness.subst outsideRefinement⟩⟩

theorem outside_refinement_cannot_activate_duty
    (r : AuthorityRuling policy outside) (sameDuty : r.duty = original.subst outsideRefinement) :
    False := by
  have accepted : CharterScopeCases.approved r.duty := r.promotion.approved
  exact outside_approval_refused (sameDuty ▸ accepted)

def emergencyCondition : Judgment terminal := ⟨fun _ => Empty, fun _ _ => True⟩

theorem refuted_emergency_blocks_refinement
    (γ : model.Subst terminal (extend terminal emergencyCondition)) : False :=
  no_refinement_through_refuted_condition (C := model) (Cond := emergencyCondition)
    (fun _ evidence => (evidence.val () : Empty).elim) γ

end Halaqa.HanbaliCwF.AuthorityRulingCases
