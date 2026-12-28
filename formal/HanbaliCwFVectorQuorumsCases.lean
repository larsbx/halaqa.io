import HanbaliCwFObligationsCases
import HanbaliCwFVectorQuorums

namespace Halaqa.HanbaliCwF.VectorQuorumCases

open DischargeCases (Judgment Term terminal model sums)

def units : UnitStructure model where
  unit := ⟨fun _ => Unit, fun _ _ => True⟩
  tt := ⟨fun _ => (), fun _ _ => True.intro⟩
  unit_subst := by intros; rfl

def membershipSums : SumStructure model where
  empty := ⟨fun _ => Empty, fun _ _ => False⟩
  sum := fun A B => ⟨fun x => Sum (A.Witness x) (B.Witness x),
    fun x s => match s with
      | .inl a => A.marked x a
      | .inr b => B.marked x b⟩

def people : Judgment terminal := ⟨fun _ => Fin 5, fun _ _ => True⟩

def person (who : Fin 5) : Term terminal people :=
  ⟨fun _ => who, fun _ _ => True.intro⟩

def equalAgent {Δ : model.Ctx} (γ : model.Subst Δ terminal)
    (a b : model.Dalil Δ (model.substHukm people γ)) : Judgment Δ :=
  ⟨fun x => PLift (a.val x = b.val x), fun _ _ => True⟩

def distinctAgent {Δ : model.Ctx} (γ : model.Subst Δ terminal)
    (a b : model.Dalil Δ (model.substHukm people γ)) : Judgment Δ :=
  ⟨fun x => PLift (a.val x ≠ b.val x), fun _ _ => True⟩

def committee (n : Nat) : SufficiencyCriterion model terminal :=
  nAgentQuorumCriterion sums units membershipSums people n equalAgent distinctAgent

def solo : Term terminal (committee 1).Qualified :=
  ⟨fun _ => ⟨⟨(2 : Fin 5), ()⟩, ⟨(), ()⟩⟩, fun _ _ => ⟨⟨True.intro, True.intro⟩, ⟨True.intro, True.intro⟩⟩⟩

def repeated : Term terminal (AgentVec sums units people 2) :=
  AgentVec.cons sums units (n := 1) (person 0)
    (AgentVec.cons sums units (n := 0) (person 0) (AgentVec.nil sums units people))

theorem repeated_pair_rejected
    (evidence : (AllDistinct sums units (distinctAgent (model.id terminal)) (n := 2) repeated).Witness ()) :
    False :=
  evidence.1.1.down rfl

def four : Term terminal (AgentVec sums units people 4) :=
  AgentVec.cons sums units (n := 3) (person 0)
    (AgentVec.cons sums units (n := 2) (person 1)
      (AgentVec.cons sums units (n := 1) (person 2)
        (AgentVec.cons sums units (n := 0) (person 3) (AgentVec.nil sums units people))))

/-- The evidence records the three comparisons for 0, two for 1, and one for 2. -/
def fourDistinct :
    (AllDistinct sums units (distinctAgent (model.id terminal)) (n := 4) four).Witness () :=
  ⟨⟨⟨show (0 : Fin 5) ≠ 1 from by decide⟩,
      ⟨⟨show (0 : Fin 5) ≠ 2 from by decide⟩,
        ⟨⟨show (0 : Fin 5) ≠ 3 from by decide⟩, ()⟩⟩⟩,
    ⟨⟨⟨show (1 : Fin 5) ≠ 2 from by decide⟩,
        ⟨⟨show (1 : Fin 5) ≠ 3 from by decide⟩, ()⟩⟩,
      ⟨⟨⟨show (2 : Fin 5) ≠ 3 from by decide⟩, ()⟩, ⟨(), ()⟩⟩⟩⟩

def fourQualified : Term terminal (committee 4).Qualified :=
  ⟨fun _ => ⟨four.val (), fourDistinct⟩,
    fun _ _ => ⟨four.property () True.intro,
      ⟨⟨True.intro, ⟨True.intro, ⟨True.intro, True.intro⟩⟩⟩,
        ⟨⟨True.intro, ⟨True.intro, True.intro⟩⟩,
          ⟨⟨True.intro, True.intro⟩, ⟨True.intro, True.intro⟩⟩⟩⟩⟩⟩

def fourth_is_member : (committee 4).Member.Witness ⟨⟨(), fourQualified.val ()⟩, (3 : Fin 5)⟩ :=
  .inr (.inr (.inr (.inl ⟨rfl⟩)))

theorem unlisted_agent_has_no_membership
    (membership : (committee 4).Member.Witness ⟨⟨(), fourQualified.val ()⟩, (4 : Fin 5)⟩) : False := by
  change Sum (PLift ((4 : Fin 5) = 0)) (Sum (PLift ((4 : Fin 5) = 1))
    (Sum (PLift ((4 : Fin 5) = 2)) (Sum (PLift ((4 : Fin 5) = 3)) Empty))) at membership
  rcases membership with h | h | h | h | empty
  · exact (show (4 : Fin 5) ≠ 0 from by decide) h.down
  · exact (show (4 : Fin 5) ≠ 1 from by decide) h.down
  · exact (show (4 : Fin 5) ≠ 2 from by decide) h.down
  · exact (show (4 : Fin 5) ≠ 3 from by decide) h.down
  · exact empty.elim

end Halaqa.HanbaliCwF.VectorQuorumCases
