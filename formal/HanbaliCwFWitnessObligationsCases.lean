import HanbaliCwFWitnessDesignationSetCases
import HanbaliCwFWitnessObligations

namespace Halaqa.HanbaliCwF.WitnessObligationCases

open FiniteSetCases
  (SetCwF SetPi SetSigma SetUnit policy designates multiAgentDuty agent
    executiveRuling otherAgentsReleased communityRelease)

def teamDuty : Duty SetCwF Unit :=
  ⟨.fardKifayah, fun _ => Fin 3, fun _ => Unit, fun _ => Unit⟩

def teamMember (who : Fin 3) : teamDuty.Bearer := fun _ => who
def onlyTeam : teamDuty.Unit := fun _ => ()

theorem uniqueTeam : StableUnique onlyTeam := by
  apply (stableUnique_iff_generic (C := SetCwF) (A := teamDuty.Qualified) onlyTeam).mpr
  funext point
  exact @Subsingleton.elim Unit inferInstance (point.2 : Unit) ()

def teamRules : PersonalPolicy policy teamDuty where
  live := True
  feasible := fun _ => True
  needsContribution := fun bearer _ => (bearer ()).val < 2
  approvesFactual := fun _ bearer => (bearer ()).val < 2
  approvesAct := fun _ _ _ => False
  ownPerformance := fun _ _ _ => Empty
  assurance := fun _ _ => Empty
  alternativeRelease := fun _ _ => Empty

def refusingRules : PersonalPolicy policy teamDuty :=
  { teamRules with approvesFactual := fun _ _ => False }

theorem unique_team_does_not_individualize_every_bearer :
    StableUnique onlyTeam ∧ ¬ teamRules.Indispensable (teamMember 2) := by
  refine ⟨uniqueTeam, ?_⟩
  intro necessary
  exact (by decide : ¬ (2 < 2)) (necessary.2 onlyTeam True.intro)

theorem stable_unique_evidence_without_personal_approval :
    Nonempty (SetCwF.Dalil Unit (SetPi.pi teamDuty.Qualified teamDuty.Discharge)) ∧
      ¬ PersonalObligation refusingRules () (.factual (teamMember 0)) := by
  refine ⟨(stableUnique_discharge_iff (D := teamDuty) SetPi SetSigma uniqueTeam).mp ?_, ?_⟩
  · exact ⟨fun _ => ⟨(), ()⟩⟩
  · exact no_factual_obligation_without_approval (fun refused => refused)

def rules : PersonalPolicy policy multiAgentDuty where
  live := True
  feasible := fun unit => unit () ≠ (2 : Fin 3)
  needsContribution := fun bearer unit =>
    bearer () = (0 : Fin 3) ∨
      (bearer () = (1 : Fin 3) ∧ unit () = (0 : Fin 3)) ∨
      (bearer () = (2 : Fin 3) ∧ unit () = (1 : Fin 3))
  approvesFactual := fun _ bearer => bearer () = (0 : Fin 3)
  approvesAct := fun _ seat act =>
    match act with
    | .performPersonally => seat.bearer () = seat.unit ()
    | .ensurePerformance => seat.bearer () = (1 : Fin 3) ∧ seat.unit () = (0 : Fin 3)
  ownPerformance := fun bearer designated _ =>
    PLift (bearer () = (0 : Fin 3) ∧ ∀ unit, designated = some unit → unit () = (0 : Fin 3))
  assurance := fun seat _ =>
    PLift (seat.bearer () = (1 : Fin 3) ∧ seat.unit () = (0 : Fin 3))
  alternativeRelease := fun _ _ => Empty

theorem indispensable_with_multiple_units :
    PersonalObligation rules () (.factual (agent 0)) ∧
      ∃ left right, rules.feasible left ∧ rules.feasible right ∧ left ≠ right := by
  have first : rules.feasible (agent 0) := by
    change (0 : Fin 3) ≠ 2
    decide
  have second : rules.feasible (agent 1) := by
    change (1 : Fin 3) ≠ 2
    decide
  have necessary : rules.Indispensable (agent 0) :=
    ⟨⟨agent 0, first⟩, fun _ _ => Or.inl rfl⟩
  refine ⟨.factual rfl (fun _ => ()) True.intro necessary rfl,
    agent 0, agent 1, first, second, ?_⟩
  intro same
  exact (by decide : (0 : Fin 3) ≠ 1) (congrFun same ())

def personalSeat : Designation multiAgentDuty := ⟨agent 1, agent 1⟩
def assuranceSeat : Designation multiAgentDuty := ⟨agent 1, agent 0⟩

def assuranceRuling : ScopedRuling policy designates Unit where
  issuer := ()
  duty := multiAgentDuty
  standing := fun _ => ()
  communal := rfl
  basis := .executive assuranceSeat
  approved := rfl

theorem personalOrder : PersonalObligation rules () (.executive personalSeat .performPersonally) :=
  (executiveRuling 1).executiveObligation rules rfl True.intro (fun _ => rfl)

theorem assuranceOrder : PersonalObligation rules () (.executive assuranceSeat .ensurePerformance) :=
  assuranceRuling.executiveObligation rules rfl True.intro (fun _ => ⟨rfl, rfl⟩)

theorem community_released_while_personal_order_remains :
    Nonempty (Released communityRelease SetSigma (agent 1)) ∧
      PersonalObligation rules () (.executive personalSeat .performPersonally) ∧
      ¬ PersonalReleased rules () (.executive personalSeat .performPersonally) := by
  refine ⟨⟨otherAgentsReleased.1⟩, personalOrder, ?_⟩
  intro released
  rcases released.2 with direct | alternative
  · obtain ⟨receipt⟩ := direct
    have evidence := receipt ()
    change PLift ((1 : Fin 3) = (0 : Fin 3) ∧ _) at evidence
    exact (by decide : (1 : Fin 3) ≠ 0) evidence.down.1
  · obtain ⟨receipt⟩ := alternative
    exact (receipt () : Empty).elim

theorem assurance_releases_named_bearer :
    PersonalReleased rules () (.executive assuranceSeat .ensurePerformance) := by
  refine ⟨assuranceOrder, Or.inl ⟨fun _ => ?_⟩⟩
  change PLift ((1 : Fin 3) = 1 ∧ (0 : Fin 3) = 0)
  exact ⟨⟨rfl, rfl⟩⟩

def policyHistory (time : Nat) : PersonalPolicy policy multiAgentDuty :=
  if time = 0 then rules else { rules with live := False }

theorem verified_release_survives_revocation :
    PersonalReleasedBy policyHistory () (.executive assuranceSeat .ensurePerformance) 1 ∧
      ¬ PersonalObligation (policyHistory 1) () (.executive assuranceSeat .ensurePerformance) := by
  refine ⟨personal_release_history_persists (policyAt := policyHistory) (n := 0)
    assurance_releases_named_bearer (by decide), ?_⟩
  intro obligation
  cases obligation with
  | executive _ _ live _ =>
    change False at live
    exact live

#print axioms Halaqa.HanbaliCwF.stableUnique_discharge_iff
#print axioms Halaqa.HanbaliCwF.ScopedRuling.executiveObligation
#print axioms Halaqa.HanbaliCwF.WitnessObligationCases.stable_unique_evidence_without_personal_approval
#print axioms Halaqa.HanbaliCwF.WitnessObligationCases.community_released_while_personal_order_remains

end Halaqa.HanbaliCwF.WitnessObligationCases
