import HanbaliCwFScopedRulingsCases
import HanbaliCwFVectorQuorumsCases
import HanbaliCwFWitnessDesignation

namespace Halaqa.HanbaliCwF.WitnessDesignationCases

open DischargeCases (Judgment Term terminal extend model products sums)
open VectorQuorumCases (units)
open AuthorityRulingCases (policy)
open CharterScopeCases (within withinRefinement within_scope outsideRefinement originalRuling)

def qualified : Judgment terminal := ⟨fun _ => Bool, fun _ _ => True⟩

/-- Either agent is qualified. In this snapshot, only the second has performed. -/
def performed : Judgment (extend terminal qualified) :=
  ⟨fun x => PLift (x.2 = true), fun _ _ => True⟩

def duty : Duty model terminal := ⟨.fardKifayah, qualified, qualified, performed⟩

def agent (who : Bool) : Term terminal qualified :=
  ⟨fun _ => who, fun _ _ => True.intro⟩

def designated (who : Bool) : Designation duty := ⟨agent who, agent who⟩

def executiveApproval : ExecutiveApproval policy :=
  fun _ target _ => CharterScopeCases.approved target

def executive (who : Bool) : ScopedRuling policy executiveApproval terminal where
  issuer := true
  duty := duty
  standing := ⟨fun _ => ⟨rfl⟩, fun _ _ => True.intro⟩
  communal := rfl
  basis := .executive (designated who)
  approved := ⟨rfl, originalRuling.approved.2⟩

theorem executive_designation_does_not_require_uniqueness
    (unique : TaayyunWitness model duty.Qualified) : False := by
  have stable : StableUnique (C := model) unique.unit :=
    (stableUnique_iff_generic (C := model) unique.unit).mpr unique.generic
  have equal := (witness_eq_of_stableUnique stable (agent false)).trans
    (witness_eq_of_stableUnique stable (agent true)).symm
  exact Bool.noConfusion (congrArg (fun term : Term terminal qualified => term.val ()) equal)

def secondPerformance : duty.Performance (agent true) :=
  ⟨fun _ => ⟨rfl⟩, fun _ _ => True.intro⟩

def communalByOther : (executive false).duty.Discharged products sums :=
  sums.pair (B := performed) (agent true) secondPerformance

/-- Communal discharge can exist while the individually designated duty is open. -/
theorem other_performer_cannot_discharge_executive_order
    (ev : ((executive false).activeDuty units).Discharged products sums) : False :=
  Bool.noConfusion (((designated false).performanceOfActive units products sums ev).val ()).down

def designatedSecondDischarge : ((executive true).activeDuty units).Discharged products sums :=
  (designated true).activeOfPerformance units products sums secondPerformance

def designated_performance_discharges_community : duty.Discharged products sums :=
  (executive true).activeToCommunal units products sums designatedSecondDischarge

def factual : ScopedRuling policy executiveApproval terminal :=
  ScopedRuling.ofFactual AuthorityRulingCases.issued executiveApproval

theorem factual_transfers_both_ways :
    Nonempty (factual.duty.Discharged products sums) ↔
      Nonempty ((factual.activeDuty units).Discharged products sums) :=
  factual.factual_discharge_iff units products sums AuthorityRulingCases.issued.promotion.witness rfl

def executiveInside : ScopedRuling policy executiveApproval within :=
  (executive false).subst withinRefinement (model.substDalil (executive false).standing withinRefinement)
    (CharterScopeCases.charter.preserves duty withinRefinement (executive false).approved within_scope)

theorem executive_outside_approval_refused :
    ¬ ((executive false).basis.subst outsideRefinement).Approved policy
        executiveApproval (executive false).issuer := by
  intro approval
  exact Bool.noConfusion (approval.2 false true True.intro True.intro)

end Halaqa.HanbaliCwF.WitnessDesignationCases
