import HanbaliCwFObligationsCases
import HanbaliCwFScopedDuties

namespace Halaqa.HanbaliCwF.ScopedDutyCases

open DischargeCases (Judgment Term terminal extend model products sums)

def residents : Judgment terminal := ⟨fun _ => Bool, fun _ _ => True⟩

/-- A pair records which of the two residents participated. Both are needed. -/
def quorum : Judgment terminal :=
  ⟨fun _ => Bool × Bool, fun _ participation => participation = (true, true)⟩

def performed : Judgment (extend terminal quorum) :=
  ⟨fun x => PLift (x.2 = (true, true)), fun _ _ => True⟩

def duty (mode : DutyMode) : Duty model terminal := ⟨mode, residents, quorum, performed⟩

def resident (who : Bool) : Term terminal residents :=
  ⟨fun _ => who, fun _ _ => True.intro⟩

def both : Term terminal quorum := ⟨fun _ => (true, true), fun _ _ => rfl⟩

def discharge : (duty .fardKifayah).Discharged products sums :=
  sums.pair (B := performed) both ⟨fun _ => ⟨rfl⟩, fun _ _ => True.intro⟩

def releaseRule (mode : DutyMode) : ReleaseRule (duty mode) :=
  ⟨fun _ _ => False, fun _ => True⟩

def communalCoverage : FullReleaseCoverage (releaseRule .fardKifayah) where
  individual := fun impossible => nomatch impossible
  communal := fun _ _ => True.intro

def quorum_releases_either_bearer (who : Bool) :
    Released (releaseRule .fardKifayah) sums (resident who) :=
  fullDischargeReleasesAll products sums communalCoverage discharge (resident who)

theorem one_person_fails_quorum
    (one : Term terminal quorum) (onlyFirst : one.val () = (true, false)) : False := by
  have h := (one.property () True.intro).symm.trans onlyFirst
  exact Bool.noConfusion (congrArg Prod.snd h)

theorem communal_route_cannot_release_an_individual_duty (who : Bool)
    (r : Released (releaseRule .fardAyn) sums (resident who)) : False := by
  obtain ⟨_, own, _⟩ := individual_release_has_direct_evidence rfl r
  exact own

def outsideReleaseScope : ReleaseRule (duty .fardKifayah) :=
  ⟨fun _ _ => False, fun _ => False⟩

theorem communal_evidence_needs_release_scope (who : Bool)
    (r : Released outsideReleaseScope sums (resident who)) : False :=
  release_requires_coverage (fun _ h => h) (fun h => h) r

end Halaqa.HanbaliCwF.ScopedDutyCases
