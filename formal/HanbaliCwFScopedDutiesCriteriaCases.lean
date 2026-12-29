import HanbaliCwFScopedDutiesCases
import HanbaliCwFScopedDutiesCriteria

namespace Halaqa.HanbaliCwF.CharterScopeCases

open DischargeCases (Context Judgment Term terminal extend pull model sums products)
open ScopedDutyCases (residents)

def soleAgent : Judgment terminal := ⟨fun _ => Unit, fun _ _ => True⟩

def sameAgent : Judgment (extend (extend terminal soleAgent) (pull soleAgent model.p)) :=
  ⟨fun x => PLift (x.1.2 = x.2), fun _ _ => True⟩

def single : SufficiencyCriterion model terminal := singleAgentCriterion soleAgent sameAgent

def performed : Judgment (extend terminal single.Qualified) :=
  ⟨fun _ => Unit, fun _ _ => True⟩

def original : Duty model terminal :=
  single.toDuty .fardKifayah soleAgent performed

def sole : Term terminal single.Qualified := ⟨fun _ => (), fun _ _ => True.intro⟩

def uniqueUnit : TaayyunWitness model original.Qualified where
  unit := sole
  generic := Subtype.ext (funext fun _ => @Subsingleton.elim Unit inferInstance _ _)

/-- The fixture permits carrying a communal approval to a context with exactly
one marked point. The original approval also supplies the communal mode. -/
def oneMarked (Γ : Context) : Prop :=
  ∃ a, Γ.marked a ∧ ∀ b, Γ.marked b → b = a

def approved {Γ : model.Ctx} (D : Duty model Γ) : Prop :=
  D.mode = .fardKifayah ∧ ∀ a b, Γ.marked a → Γ.marked b → a = b

def charter : CharterApproval model approved where
  inScope := fun {Δ} {_} _ _ => oneMarked Δ
  preserves := fun _ _ prior ⟨_, _, only⟩ =>
    ⟨prior.1, fun a b ha hb => (only a ha).trans (only b hb).symm⟩

def originalRuling : Taayyun original approved :=
  ⟨rfl, uniqueUnit, ⟨rfl, fun a b _ _ => @Subsingleton.elim Unit inferInstance a b⟩⟩

def within : Context := ⟨Bool, fun b => b = false⟩
def outside : Context := ⟨Bool, fun _ => True⟩

def withinRefinement : model.Subst within terminal := model.toAsl within
def outsideRefinement : model.Subst outside terminal := model.toAsl outside

theorem within_scope : charter.inScope original withinRefinement :=
  ⟨false, rfl, fun _ h => h⟩

def withinRuling : Taayyun (original.subst withinRefinement) approved :=
  originalRuling.carry charter withinRefinement within_scope

theorem evidence_carries_within_scope :
    model.substHukm (originalRuling.evidenceType products) withinRefinement =
      withinRuling.evidenceType products :=
  originalRuling.carried_evidence charter withinRefinement within_scope products

theorem outside_scope : ¬ charter.inScope original outsideRefinement := by
  intro scope
  obtain ⟨_, _, only⟩ := scope
  exact Bool.noConfusion ((only false True.intro).trans (only true True.intro).symm)

theorem outside_approval_refused : ¬ approved (original.subst outsideRefinement) :=
  fun h => Bool.noConfusion (h.2 false true True.intro True.intro)

def originalDischarge : original.Discharged products sums :=
  sums.pair (B := performed) sole ⟨fun _ => (), fun _ _ => True.intro⟩

/-- The same original ruling, uniqueness witness and performance evidence have
a refinement where the charter's approval is unavailable. -/
theorem uniqueness_and_performance_do_not_carry_approval :
    Nonempty (TaayyunWitness model (original.subst outsideRefinement).Qualified) ∧
    Nonempty ((original.subst outsideRefinement).Discharged products sums) ∧
    (Taayyun (original.subst outsideRefinement) approved → False) :=
  ⟨⟨uniqueUnit.subst outsideRefinement⟩,
    ⟨original.reindexDischarge outsideRefinement products sums originalDischarge⟩,
    no_promotion_without_approval outside_approval_refused⟩

def candidates : Judgment terminal :=
  ⟨fun _ => Bool × Bool, fun _ _ => True⟩

def threshold : Judgment (extend terminal candidates) :=
  ⟨fun x => PLift (x.2 = (true, true)), fun _ _ => True⟩

def participates : Judgment (extend (extend terminal candidates) (pull residents model.p)) :=
  ⟨fun x => PLift ((match (x.2 : Bool) with
    | false => (x.1.2.1 : Bool)
    | true => (x.1.2.2 : Bool)) = true), fun _ _ => True⟩

def coalition : SufficiencyCriterion model terminal :=
  coalitionQuorumCriterion sums residents candidates threshold participates

def both : Term terminal coalition.Qualified :=
  ⟨fun _ => ⟨(true, true), ⟨rfl⟩⟩, fun _ _ => ⟨True.intro, True.intro⟩⟩

def both_participate (who : Bool) :
    coalition.Member.Witness ⟨⟨(), both.val ()⟩, who⟩ :=
  ⟨by cases who <;> rfl⟩

theorem solo_candidate_not_sufficient
    (unit : Term terminal coalition.Qualified) (solo : (unit.val ()).1 = (true, false)) : False :=
  Bool.noConfusion (congrArg Prod.snd (solo.symm.trans (unit.val ()).2.down))

def distinct : Judgment (extend (extend terminal residents) (pull residents model.p)) :=
  ⟨fun x => PLift (x.1.2 ≠ x.2), fun _ _ => True⟩

def orderedUnits : Judgment terminal := pairQuorumType sums residents distinct

def listed : Judgment (extend (extend terminal orderedUnits) (pull residents model.p)) :=
  ⟨fun x => PLift (x.2 = x.1.2.1.1 ∨ x.2 = x.1.2.1.2), fun _ _ => True⟩

def pairCriterion : SufficiencyCriterion model terminal :=
  pairQuorumCriterion sums residents distinct listed

def firstThenSecond : Term terminal pairCriterion.Qualified :=
  ⟨fun _ => ⟨⟨false, true⟩, ⟨fun h => Bool.noConfusion h⟩⟩,
    fun _ _ => ⟨⟨True.intro, True.intro⟩, True.intro⟩⟩

def secondThenFirst : Term terminal pairCriterion.Qualified :=
  ⟨fun _ => ⟨⟨true, false⟩, ⟨fun h => Bool.noConfusion h⟩⟩,
    fun _ _ => ⟨⟨True.intro, True.intro⟩, True.intro⟩⟩

theorem repeated_agent_fails_pair
    (unit : Term terminal pairCriterion.Qualified)
    (repeated : (unit.val ()).1.1 = (unit.val ()).1.2) : False :=
  (unit.val ()).2.down repeated

/-- Two eligible people can give two distinct witnesses in an ordered representation. -/
theorem swapping_pair_changes_witness : firstThenSecond ≠ secondThenFirst := by
  intro equal
  exact Bool.noConfusion (congrArg
    (fun unit : Term terminal pairCriterion.Qualified => (unit.val ()).1.1) equal)

end Halaqa.HanbaliCwF.CharterScopeCases
